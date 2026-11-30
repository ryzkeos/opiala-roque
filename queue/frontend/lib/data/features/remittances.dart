import 'package:queue_shared/queue_shared.dart';

import '../errors.dart';
import '../request.dart';
import '../database.dart';

const _SELECT =
    "m.*, c.first_name || ' ' || c.last_name AS collector_name, "
    'c.code AS collector_code';
const _FROM = 'remittances m JOIN users c ON c.id = m.collector_id';

Future<Row> _remittance(Context ctx, int id) async {
  final row = await ctx.db.first('SELECT $_SELECT FROM $_FROM WHERE m.id = ?', [
    id,
  ]);
  if (row == null ||
      (ctx.role == Role.collector && row['collector_id'] != ctx.user_id)) {
    throw not_found('Cash turnover not found');
  }
  return row;
}

Future<Object?> list_remittances(Context ctx) async {
  final where = <String>[];
  final params = <Object?>[];
  if (ctx.role == Role.collector) {
    where.add('m.collector_id = ?');
    params.add(ctx.user_id);
  }
  if (ctx.query['status'] != null) {
    where.add('m.status = ?');
    params.add(ctx.query['status']);
  }
  return await paginate(
    ctx,
    select: _SELECT,
    from: _FROM,
    where: where,
    params: params,
    search_columns: ['m.code', "c.first_name || ' ' || c.last_name"],
    order_by: 'm.id DESC',
  );
}

Future<Object?> get_remittance(Context ctx) async => {
  ...await _remittance(ctx, ctx.id),
  'payments': await ctx.db.query(
    'SELECT id, code, receipt_number, amount_centavos, status, paid_at '
    'FROM payments WHERE remittance_id = ? ORDER BY id',
    [ctx.id],
  ),
  'history': await ctx.app.history('remittance', ctx.id),
};

const _UNREMITTED =
    "collector_id = ? AND method = 'cash' AND status = 'approved' AND remittance_id IS NULL";

Future<Object?> remittance_summary(Context ctx) async {
  final id = ctx.user_id;
  return {
    'ready_centavos': await ctx.db.scalar(
      'SELECT COALESCE(SUM(amount_centavos), 0) FROM payments WHERE $_UNREMITTED',
      [id],
    ),
    'ready_count': await ctx.db.scalar(
      'SELECT COUNT(*) FROM payments WHERE $_UNREMITTED',
      [id],
    ),
    'unverified_centavos': await ctx.db.scalar(
      "SELECT COALESCE(SUM(amount_centavos), 0) FROM payments WHERE collector_id = ? AND method = 'cash' AND status = 'pending'",
      [id],
    ),
  };
}

Future<Object?> create_remittance(Context ctx) async {
  final values = validate_fields(REMITTANCE_FIELDS, ctx.body);
  if (await ctx.db.scalar(
        "SELECT COUNT(*) FROM remittances WHERE collector_id = ? AND status = 'pending'",
        [ctx.user_id],
      ) >
      0) {
    throw conflict('A cash turnover is already waiting for review');
  }
  final payments = await ctx.db.query(
    'SELECT id, amount_centavos FROM payments WHERE $_UNREMITTED',
    [ctx.user_id],
  );
  if (payments.isEmpty)
    throw conflict('There is no verified cash to turn over');
  final expected = payments.fold<int>(
    0,
    (sum, p) => sum + (p['amount_centavos'] as int),
  );
  final id = await ctx.db.insert('remittances', {
    ...values,
    'collector_id': ctx.user_id,
    'expected_centavos': expected,
    'payment_count': payments.length,
    'status': 'pending',
    'created_at': ctx.app.now(),
    'updated_at': ctx.app.now(),
  });
  final code = ctx.app.make_code('TRN', id);
  await ctx.db.update('remittances', id, {'code': code});
  for (final payment in payments) {
    await ctx.db.update('payments', payment['id'] as int, {
      'remittance_id': id,
    });
  }
  await ctx.app.audit(
    ctx.user_id,
    'create',
    'remittance',
    id,
    to_status: 'pending',
    details: {
      'payment_ids': [for (final p in payments) p['id']],
      'expected_centavos': expected,
      'declared_centavos': values['declared_centavos'],
    },
  );
  await ctx.app.notify_admins(
    'Cash Turnover to Review',
    '$code ${format_money(expected)}',
    'remittance',
    id,
  );
  return Reply.json({'id': id, 'code': code}, 201);
}

Future<Object?> act_on_remittance(Context ctx) async {
  final remittance = await _remittance(ctx, ctx.id);
  final status = remittance['status'] as String;
  final transition = require_transition(
    ctx,
    REMITTANCE_FLOW,
    ctx.params['action']!,
    status,
  );
  var reason = read_reason(ctx, transition);
  final changes = <String, Object?>{
    'status': transition.to,
    'reviewed_by': ctx.user_id,
    'reviewed_at': ctx.app.now(),
    'updated_at': ctx.app.now(),
  };
  if (transition.action == 'approve') {
    final received = ctx.require_int('received_centavos');
    if (received < 0 || received > MAX_MONEY_CENTAVOS) {
      throw field_error('received_centavos', 'Enter a valid amount');
    }
    final variance = received - (remittance['expected_centavos'] as int);
    if (variance != 0) reason = ctx.require_text('reason', 'Reason');
    changes.addAll({
      'received_centavos': received,
      'variance_centavos': variance,
    });
  } else {
    await ctx.db.run(
      'UPDATE payments SET remittance_id = NULL WHERE remittance_id = ?',
      [ctx.id],
    );
  }
  changes['status_reason'] = reason;
  await ctx.db.update('remittances', ctx.id, changes);
  await ctx.app.audit(
    ctx.user_id,
    transition.action,
    'remittance',
    ctx.id,
    from_status: status,
    to_status: transition.to,
    details: {
      if (reason != null) 'reason': reason,
      if (changes['received_centavos'] != null)
        'received_centavos': changes['received_centavos'],
    },
  );
  await ctx.app.notify(
    remittance['collector_id'] as int,
    'Cash Turnover ${label_of(transition.to)}',
    '${remittance['code']}${reason == null ? '' : ': $reason'}',
    'remittance',
    ctx.id,
  );
  return await get_remittance(ctx);
}
