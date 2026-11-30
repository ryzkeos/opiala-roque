import 'dart:convert';

import 'package:queue_shared/queue_shared.dart';

import '../errors.dart';
import '../request.dart';
import '../database.dart';
import 'orders.dart';

const _SELECT =
    "v.*, b.first_name || ' ' || b.last_name AS buyer_name, "
    'b.code AS buyer_code, o.code AS order_code, o.item_name, '
    'o.total_centavos - COALESCE((SELECT SUM(t.amount_centavos) FROM transactions t '
    'WHERE t.order_id = o.id), 0) AS balance_centavos, '
    "c.first_name || ' ' || c.last_name AS collector_name";
const _FROM =
    'visits v JOIN users b ON b.id = v.buyer_id '
    'JOIN orders o ON o.id = v.order_id '
    'LEFT JOIN users c ON c.id = v.collector_id';

Row _decode(Row row) => {
  ...row,
  'address_snapshot': jsonDecode(row['address_snapshot'] as String),
  'contact_snapshot': jsonDecode(row['contact_snapshot'] as String),
};

Future<Row> _visit(Context ctx, int id) async {
  final row = await ctx.db.first('SELECT $_SELECT FROM $_FROM WHERE v.id = ?', [
    id,
  ]);
  if (row == null ||
      (ctx.role == Role.payer && row['buyer_id'] != ctx.user_id) ||
      (ctx.role == Role.collector && row['collector_id'] != ctx.user_id)) {
    throw not_found('Visit not found');
  }
  return row;
}

Future<Object?> list_visits(Context ctx) async {
  final where = <String>[];
  final params = <Object?>[];
  if (ctx.role != Role.admin) {
    where.add(ctx.role == Role.payer ? 'v.buyer_id = ?' : 'v.collector_id = ?');
    params.add(ctx.user_id);
  }
  for (final key in ['status', 'visit_date']) {
    if (ctx.query[key] != null) {
      where.add('v.$key = ?');
      params.add(ctx.query[key]);
    }
  }
  final result = await paginate(
    ctx,
    select: _SELECT,
    from: _FROM,
    where: where,
    params: params,
    search_columns: ['v.code', 'o.code', "b.first_name || ' ' || b.last_name"],
    order_by: 'v.visit_date DESC, v.collector_id, v.sequence, v.id',
  );
  return {
    ...result,
    'items': [for (final row in result['items'] as List<Row>) _decode(row)],
  };
}

Future<Object?> get_visit(Context ctx) async => {
  ..._decode(await _visit(ctx, ctx.id)),
  'history': await ctx.app.history('visit', ctx.id),
};

Future<int> _require_collector(Context ctx, int? collector_id) async {
  if (collector_id == null ||
      await ctx.db.scalar(
            "SELECT COUNT(*) FROM users WHERE id = ? AND role = 'collector' AND status = 'active'",
            [collector_id],
          ) ==
          0) {
    throw field_error('collector_id', 'Choose an active collector');
  }
  return collector_id;
}

Future<int> _next_sequence(Context ctx, int collector_id, String date) async =>
    await ctx.db.scalar(
      'SELECT COALESCE(MAX(sequence), 0) FROM visits WHERE collector_id = ? AND visit_date = ?',
      [collector_id, date],
    ) +
    1;

Future<void> _require_future_date(Context ctx, String date) async {
  if (date.compareTo(await ctx.app.today()) < 0) {
    throw field_error('visit_date', 'Choose today or a later date');
  }
}

Future<Object?> create_visit(Context ctx) async {
  final values = validate_fields(VISIT_FIELDS, ctx.body);
  final order = await order_with_totals(ctx.app, ctx.require_int('order_id'));
  if (ctx.role == Role.payer && order['buyer_id'] != ctx.user_id) {
    throw not_found();
  }
  final open_balance =
      (order['balance_centavos'] as int) - (order['pending_centavos'] as int);
  if (order['status'] != 'approved' || open_balance <= 0) {
    throw conflict('This order has nothing to collect');
  }
  if ((values['expected_centavos'] as int) > open_balance) {
    throw field_error(
      'expected_centavos',
      'The open balance is ${format_money(open_balance)}',
    );
  }
  final date = values['visit_date'] as String;
  await _require_future_date(ctx, date);
  if (await ctx.db.scalar(
        "SELECT COUNT(*) FROM visits WHERE order_id = ? AND status IN ('pending','scheduled','on_the_way','not_home')",
        [order['id']],
      ) >
      0) {
    throw conflict('This order already has an open visit');
  }
  final is_approved = ctx.role == Role.admin;
  final int? collector_id = switch (ctx.role) {
    Role.collector => ctx.user_id,
    Role.admin => await _require_collector(
      ctx,
      ctx.optional_int('collector_id'),
    ),
    Role.payer => null,
  };
  final buyer = await ctx.app.require_row('users', order['buyer_id'] as int);
  final id = await ctx.db.insert('visits', {
    ...values,
    'order_id': order['id'],
    'buyer_id': buyer['id'],
    'collector_id': collector_id,
    'sequence': is_approved
        ? await _next_sequence(ctx, collector_id!, date)
        : null,
    'address_snapshot': jsonEncode({
      for (final key in [
        'address_line',
        'barangay',
        'city',
        'province',
        'postal_code',
        'landmark',
      ])
        key: buyer[key],
    }),
    'contact_snapshot': jsonEncode({
      'name': full_name(buyer),
      'mobile': buyer['mobile'],
      'preferred_contact': buyer['preferred_contact'],
    }),
    'status': is_approved ? 'scheduled' : 'pending',
    'reviewed_by': is_approved ? ctx.user_id : null,
    'reviewed_at': is_approved ? ctx.app.now() : null,
    'created_by': ctx.user_id,
    'created_at': ctx.app.now(),
    'updated_at': ctx.app.now(),
  });
  final code = ctx.app.make_code('VIS', id);
  await ctx.db.update('visits', id, {'code': code});
  await ctx.app.audit(
    ctx.user_id,
    'create',
    'visit',
    id,
    to_status: is_approved ? 'scheduled' : 'pending',
  );
  if (is_approved) {
    await ctx.app.notify(
      collector_id!,
      'New Visit',
      '$code on $date',
      'visit',
      id,
    );
  } else {
    await ctx.app.notify_admins(
      'New Visit Request',
      '$code is waiting for review',
      'visit',
      id,
    );
  }
  return Reply.json({'id': id, 'code': code}, 201);
}

Future<Object?> act_on_visit(Context ctx) async {
  final visit = await _visit(ctx, ctx.id);
  final status = visit['status'] as String;
  final transition = require_transition(
    ctx,
    VISIT_FLOW,
    ctx.params['action']!,
    status,
  );
  final reason = read_reason(ctx, transition);
  final changes = <String, Object?>{
    'status': transition.to,
    'status_reason': reason,
    'updated_at': ctx.app.now(),
  };
  int? collector_id = visit['collector_id'] as int?;
  switch (transition.action) {
    case 'approve':
      collector_id = await _require_collector(
        ctx,
        ctx.optional_int('collector_id') ?? collector_id,
      );
      final date = visit['visit_date'] as String;
      if (date.compareTo(await ctx.app.today()) < 0) {
        throw conflict(
          'The visit date has passed. Reject it and make a new one',
        );
      }
      changes.addAll({
        'collector_id': collector_id,
        'sequence': await _next_sequence(ctx, collector_id, date),
        'reviewed_by': ctx.user_id,
        'reviewed_at': ctx.app.now(),
      });
    case 'reject':
      changes.addAll({
        'reviewed_by': ctx.user_id,
        'reviewed_at': ctx.app.now(),
      });
    case 'start':
      if ((visit['visit_date'] as String).compareTo(await ctx.app.today()) >
          0) {
        throw conflict('This visit is for a later date');
      }
      if (await ctx.db.scalar(
            "SELECT COUNT(*) FROM visits WHERE collector_id = ? AND status = 'on_the_way'",
            [ctx.user_id],
          ) >
          0) {
        throw conflict('Finish your current visit first');
      }
      changes['started_at'] = ctx.app.now();
    case 'not_home':
      changes['finished_at'] = ctx.app.now();
    case 'reschedule':
      final date = ctx.body['visit_date'];
      if (date is! String || !is_valid_date(date)) {
        throw field_error('visit_date', 'Use the format YYYY-MM-DD');
      }
      await _require_future_date(ctx, date);
      changes.addAll({
        'visit_date': date,
        'sequence': null,
        'started_at': null,
        'finished_at': null,
      });
  }
  await ctx.db.update('visits', ctx.id, changes);
  await ctx.app.audit(
    ctx.user_id,
    transition.action,
    'visit',
    ctx.id,
    from_status: status,
    to_status: transition.to,
    details: {
      if (reason != null) 'reason': reason,
      if (transition.action == 'reschedule') ...{
        'old_date': visit['visit_date'],
        'new_date': changes['visit_date'],
      },
    },
  );
  final message = '${visit['code']}${reason == null ? '' : ': $reason'}';
  await ctx.app.notify(
    visit['buyer_id'] as int,
    'Visit ${label_of(transition.to)}',
    message,
    'visit',
    ctx.id,
  );
  if (collector_id != null && collector_id != ctx.user_id) {
    await ctx.app.notify(
      collector_id,
      'Visit ${label_of(transition.to)}',
      message,
      'visit',
      ctx.id,
    );
  }
  if (transition.to == 'pending') {
    await ctx.app.notify_admins('Visit Needs Review', message, 'visit', ctx.id);
  }
  return {
    ..._decode(
      (await ctx.db.first('SELECT $_SELECT FROM $_FROM WHERE v.id = ?', [
        ctx.id,
      ]))!,
    ),
    'history': await ctx.app.history('visit', ctx.id),
  };
}

Future<Object?> reorder_visits(Context ctx) async {
  final date = ctx.require_text('visit_date', 'Visit Date', 10);
  final collector_id = ctx.role == Role.collector
      ? ctx.user_id
      : await _require_collector(ctx, ctx.optional_int('collector_id'));
  final raw = ctx.body['ids'];
  if (raw is! List || raw.any((id) => id is! int)) {
    throw bad_request('Send the visit order');
  }
  final ids = raw.cast<int>();
  final current = {
    for (final row in await ctx.db.query(
      "SELECT id FROM visits WHERE collector_id = ? AND visit_date = ? AND status IN ('scheduled','on_the_way')",
      [collector_id, date],
    ))
      row['id'] as int,
  };
  if (ids.length != current.length ||
      ids.toSet().length != ids.length ||
      !current.containsAll(ids)) {
    throw conflict('The visit list changed. Refresh and try again');
  }
  for (var i = 0; i < ids.length; i++) {
    await ctx.db.update('visits', ids[i], {
      'sequence': i + 1,
      'updated_at': ctx.app.now(),
    });
  }
  await ctx.app.audit(
    ctx.user_id,
    'reorder',
    'visit_list',
    collector_id,
    details: {'visit_date': date, 'ids': ids},
  );
  return {'ok': true};
}
