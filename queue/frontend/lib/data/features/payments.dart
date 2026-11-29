import 'package:queue_shared/queue_shared.dart';

import '../errors.dart';
import '../request.dart';
import '../database.dart';
import 'orders.dart';

const _SELECT =
    "p.*, b.first_name || ' ' || b.last_name AS buyer_name, "
    'b.code AS buyer_code, o.code AS order_code, o.item_name, '
    "c.first_name || ' ' || c.last_name AS collector_name, "
    "r.first_name || ' ' || r.last_name AS reviewer_name";
const _FROM =
    'payments p JOIN users b ON b.id = p.buyer_id '
    'JOIN users c ON c.id = p.collector_id '
    'JOIN orders o ON o.id = p.order_id '
    'LEFT JOIN users r ON r.id = p.reviewed_by';

const _MAX_OFFLINE_DAYS = 7;

Future<Row> _payment(Context ctx, int id) async {
  final row = await ctx.db.first('SELECT $_SELECT FROM $_FROM WHERE p.id = ?', [
    id,
  ]);
  if (row == null ||
      (ctx.role == Role.payer && row['buyer_id'] != ctx.user_id) ||
      (ctx.role == Role.collector && row['collector_id'] != ctx.user_id)) {
    throw not_found('Payment not found');
  }
  return row;
}

Future<Object?> list_payments(Context ctx) async {
  final where = <String>[];
  final params = <Object?>[];
  if (ctx.role != Role.admin) {
    where.add(ctx.role == Role.payer ? 'p.buyer_id = ?' : 'p.collector_id = ?');
    params.add(ctx.user_id);
  }
  for (final key in ['status', 'method']) {
    if (ctx.query[key] != null) {
      where.add('p.$key = ?');
      params.add(ctx.query[key]);
    }
  }
  return await paginate(
    ctx,
    select: _SELECT,
    from: _FROM,
    where: where,
    params: params,
    search_columns: [
      'p.code',
      'p.receipt_number',
      'p.reference_number',
      'o.code',
      "b.first_name || ' ' || b.last_name",
    ],
    order_by: ctx.query['status'] == 'pending' ? 'p.id' : 'p.id DESC',
  );
}

Future<Object?> get_payment(Context ctx) async {
  final settings = await ctx.app.settings();
  return {
    ...await _payment(ctx, ctx.id),
    'shop': {
      for (final key in ['shop_name', 'shop_address', 'shop_contact'])
        key: settings[key],
    },
    'entries': await ctx.db.query(
      'SELECT entry_type, amount_centavos, balance_after_centavos, created_at '
      'FROM transactions WHERE payment_id = ? ORDER BY id',
      [ctx.id],
    ),
    'history': await ctx.app.history('payment', ctx.id),
  };
}

String _read_paid_at(Context ctx) {
  final value = ctx.body['paid_at'];
  if (value == null) return ctx.app.now();
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null || !parsed.isUtc) {
    throw field_error('paid_at', 'Enter a valid date and time');
  }
  final now = ctx.app.clock();
  if (parsed.isAfter(now.add(const Duration(minutes: 5)))) {
    throw field_error('paid_at', 'Check the date and time on this device');
  }
  if (parsed.isBefore(now.subtract(const Duration(days: _MAX_OFFLINE_DAYS)))) {
    throw field_error(
      'paid_at',
      'Older than $_MAX_OFFLINE_DAYS days. Tell the admin, then record it again with a note',
    );
  }
  return parsed.toIso8601String();
}

Future<Object?> create_payment(Context ctx) async {
  final values = validate_fields(PAYMENT_FIELDS, ctx.body);
  final order = await order_with_totals(ctx.app, ctx.require_int('order_id'));
  if (order['status'] != 'approved') {
    throw conflict(
      '${order['code']} is ${label_of(order['status'] as String)} and cannot take payments',
    );
  }
  final open_balance =
      (order['balance_centavos'] as int) - (order['pending_centavos'] as int);
  final amount = values['amount_centavos'] as int;
  if (amount > open_balance) {
    throw field_error(
      'amount_centavos',
      'The open balance is ${format_money(open_balance)}',
    );
  }
  final method = values['method'] as String;
  String? reference = (values['reference_number'] as String?)
      ?.toUpperCase()
      .replaceAll(' ', '');
  if (method == 'cash') {
    reference = null;
  } else {
    if (reference == null) {
      throw field_error('reference_number', 'Enter the reference number');
    }
    if (await ctx.db.scalar(
          'SELECT COUNT(*) FROM payments WHERE method = ? AND reference_number = ? '
          "AND status IN ('pending','approved')",
          [method, reference],
        ) >
        0) {
      throw field_error(
        'reference_number',
        'This reference number was already used',
      );
    }
  }
  final proof_id = ctx.optional_int('proof_upload_id');
  if (proof_id != null &&
      await ctx.db.scalar(
            "SELECT COUNT(*) FROM uploads WHERE id = ? AND owner_id = ? AND purpose = 'payment_proof'",
            [proof_id, ctx.user_id],
          ) ==
          0) {
    throw field_error('proof_upload_id', 'Upload the photo again');
  }
  final ticket_id = ctx.optional_int('ticket_id');
  if (ticket_id != null &&
      await ctx.db.scalar(
            'SELECT COUNT(*) FROM tickets WHERE id = ? AND served_by = ? AND buyer_id = ?',
            [ticket_id, ctx.user_id, order['buyer_id']],
          ) ==
          0) {
    throw field_error('ticket_id', 'This ticket does not match');
  }
  final visit_id = ctx.optional_int('visit_id');
  Row? visit;
  if (visit_id != null) {
    visit = await ctx.db.first(
      'SELECT * FROM visits WHERE id = ? AND collector_id = ? AND order_id = ?',
      [visit_id, ctx.user_id, order['id']],
    );
    if (visit == null) {
      throw field_error('visit_id', 'This visit does not match');
    }
  }
  final id = await ctx.db.insert('payments', {
    ...values,
    'reference_number': reference,
    'order_id': order['id'],
    'buyer_id': order['buyer_id'],
    'collector_id': ctx.user_id,
    'ticket_id': ticket_id,
    'visit_id': visit_id,
    'paid_at': _read_paid_at(ctx),
    'proof_upload_id': proof_id,
    'status': 'pending',
    'created_at': ctx.app.now(),
    'updated_at': ctx.app.now(),
  });
  final code = ctx.app.make_code('PAY', id);
  await ctx.db.update('payments', id, {'code': code});
  await ctx.app.audit(
    ctx.user_id,
    'create',
    'payment',
    id,
    to_status: 'pending',
    details: {'amount_centavos': amount},
  );
  if (visit != null &&
      const ['scheduled', 'on_the_way', 'not_home'].contains(visit['status'])) {
    await ctx.db.update('visits', visit_id!, {
      'status': 'collected',
      'finished_at': ctx.app.now(),
      'updated_at': ctx.app.now(),
    });
    await ctx.app.audit(
      ctx.user_id,
      'collect',
      'visit',
      visit_id,
      from_status: visit['status'] as String,
      to_status: 'collected',
    );
  }
  await ctx.app.notify_admins(
    'Payment to Verify',
    '$code for ${order['code']}',
    'payment',
    id,
  );
  await ctx.app.notify(
    order['buyer_id'] as int,
    'Payment Recorded',
    '${format_money(amount)} for ${order['code']} is waiting for verification',
    'payment',
    id,
  );
  return Reply.json({'id': id, 'code': code}, 201);
}

Future<void> _post_entry(
  Context ctx,
  Row payment,
  String entry_type,
  int amount,
  String receipt_number,
) async {
  final order = await order_with_totals(ctx.app, payment['order_id'] as int);
  await ctx.db.insert('transactions', {
    'entry_type': entry_type,
    'payment_id': payment['id'],
    'order_id': payment['order_id'],
    'buyer_id': payment['buyer_id'],
    'collector_id': payment['collector_id'],
    'method': payment['method'],
    'amount_centavos': amount,
    'receipt_number': receipt_number,
    'balance_after_centavos': (order['balance_centavos'] as int) - amount,
    'recorded_by': ctx.user_id,
    'created_at': ctx.app.now(),
  });
}

Future<Object?> act_on_payment(Context ctx) async {
  final payment = await _payment(ctx, ctx.id);
  final status = payment['status'] as String;
  final transition = require_transition(
    ctx,
    PAYMENT_FLOW,
    ctx.params['action']!,
    status,
  );
  final reason = read_reason(ctx, transition);
  final order = await order_with_totals(ctx.app, payment['order_id'] as int);
  final amount = payment['amount_centavos'] as int;
  final changes = <String, Object?>{
    'status': transition.to,
    'updated_at': ctx.app.now(),
  };
  switch (transition.action) {
    case 'approve':
      if (order['status'] != 'approved' ||
          amount > (order['balance_centavos'] as int)) {
        throw conflict('The order can no longer take this payment');
      }
      final year = (await ctx.app.today()).substring(0, 4);
      final sequence = await ctx.app.next_sequence('receipt_$year');
      final receipt = 'AR-$year-${sequence.toString().padLeft(6, '0')}';
      changes.addAll({
        'receipt_number': receipt,
        'reviewed_by': ctx.user_id,
        'reviewed_at': ctx.app.now(),
      });
      await _post_entry(ctx, payment, 'payment', amount, receipt);
      if (amount == order['balance_centavos']) {
        await ctx.db.update('orders', order['id'] as int, {
          'status': 'paid',
          'updated_at': ctx.app.now(),
        });
        await ctx.app.audit(
          ctx.user_id,
          'pay',
          'order',
          order['id'] as int,
          from_status: 'approved',
          to_status: 'paid',
        );
      }
    case 'reject':
      changes.addAll({
        'status_reason': reason,
        'reviewed_by': ctx.user_id,
        'reviewed_at': ctx.app.now(),
      });
      await ctx.db.run(
        "UPDATE orders SET hold_expires_at = ? WHERE id = ? AND status = 'approved'",
        [await hold_deadline(ctx.app), order['id']],
      );
    case 'void':
      if (order['status'] == 'released') {
        throw conflict('The item was already released');
      }
      final remittance_id = payment['remittance_id'] as int?;
      if (remittance_id != null &&
          (await ctx.app.require_row('remittances', remittance_id))['status'] ==
              'pending') {
        throw conflict(
          'Review the cash turnover that holds this payment first',
        );
      }
      changes.addAll({
        'void_reason': reason,
        'voided_by': ctx.user_id,
        'voided_at': ctx.app.now(),
      });
      await _post_entry(
        ctx,
        payment,
        'void',
        -amount,
        payment['receipt_number'] as String,
      );
      if (order['status'] == 'paid') {
        await ctx.db.update('orders', order['id'] as int, {
          'status': 'approved',
          'hold_expires_at': await hold_deadline(ctx.app),
          'updated_at': ctx.app.now(),
        });
        await ctx.app.audit(
          ctx.user_id,
          'reopen',
          'order',
          order['id'] as int,
          from_status: 'paid',
          to_status: 'approved',
        );
        await ctx.db.run(
          "UPDATE tickets SET status = 'cancelled', status_reason = 'A payment was voided' "
          "WHERE order_id = ? AND purpose = 'claim_item' AND status IN ('pending','waiting','skipped')",
          [order['id']],
        );
      }
  }
  await ctx.db.update('payments', ctx.id, changes);
  await ctx.app.audit(
    ctx.user_id,
    transition.action,
    'payment',
    ctx.id,
    from_status: status,
    to_status: transition.to,
    details: reason == null ? null : {'reason': reason},
  );
  for (final user_id in [payment['buyer_id'], payment['collector_id']]) {
    await ctx.app.notify(
      user_id as int,
      'Payment ${label_of(transition.to)}',
      '${payment['code']} ${format_money(amount)}'
          '${reason == null ? '' : ': $reason'}',
      'payment',
      ctx.id,
    );
  }
  return await get_payment(ctx);
}
