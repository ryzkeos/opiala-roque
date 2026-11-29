import 'package:queue_shared/queue_shared.dart';

import '../app_core.dart';
import '../errors.dart';
import '../request.dart';
import '../database.dart';

const _PAID =
    'COALESCE((SELECT SUM(t.amount_centavos) FROM transactions t WHERE t.order_id = o.id), 0)';
const _PENDING =
    "COALESCE((SELECT SUM(p.amount_centavos) FROM payments p WHERE p.order_id = o.id AND p.status = 'pending'), 0)";
const _SELECT =
    'o.*, $_PAID AS paid_centavos, $_PENDING AS pending_centavos, '
    'o.total_centavos - $_PAID AS balance_centavos, '
    "b.first_name || ' ' || b.last_name AS buyer_name, b.code AS buyer_code, "
    'b.mobile AS buyer_mobile';
const _FROM = 'orders o JOIN users b ON b.id = o.buyer_id';

Future<Row> order_with_totals(App app, int id) async {
  final row = await app.db.first('SELECT $_SELECT FROM $_FROM WHERE o.id = ?', [
    id,
  ]);
  if (row == null) throw not_found('Order not found');
  return row;
}

Future<int> resolve_buyer_id(Context ctx) async {
  if (ctx.role == Role.payer) return ctx.user_id;
  final buyer_id = ctx.require_int('buyer_id');
  final found = await ctx.db.scalar(
    "SELECT COUNT(*) FROM users WHERE id = ? AND role = 'payer' AND status = 'active'",
    [buyer_id],
  );
  if (found == 0) throw field_error('buyer_id', 'Choose an active buyer');
  return buyer_id;
}

Future<Object?> list_orders(Context ctx) async {
  final where = <String>[];
  final params = <Object?>[];
  if (ctx.role == Role.payer) {
    where.add('o.buyer_id = ?');
    params.add(ctx.user_id);
  }
  if (ctx.query['status'] != null) {
    where.add('o.status = ?');
    params.add(ctx.query['status']);
  }
  final buyer_id = int.tryParse(ctx.query['buyer_id'] ?? '');
  if (buyer_id != null) {
    where.add('o.buyer_id = ?');
    params.add(buyer_id);
  }
  return await paginate(
    ctx,
    select: _SELECT,
    from: _FROM,
    where: where,
    params: params,
    search_columns: [
      'o.code',
      'o.item_name',
      "b.first_name || ' ' || b.last_name",
    ],
    order_by: ctx.query['status'] == 'pending' ? 'o.id' : 'o.id DESC',
  );
}

Future<Object?> get_order(Context ctx) async {
  final order = await order_with_totals(ctx.app, ctx.id);
  if (ctx.role == Role.payer && order['buyer_id'] != ctx.user_id) {
    throw not_found();
  }
  return {
    ...order,
    'payments': await ctx.db.query(
      'SELECT id, code, amount_centavos, method, status, receipt_number, paid_at '
      'FROM payments WHERE order_id = ? ORDER BY id',
      [ctx.id],
    ),
    'history': await ctx.app.history('order', ctx.id),
  };
}

Future<Object?> create_order(Context ctx) async {
  final buyer_id = await resolve_buyer_id(ctx);
  final values = validate_fields(ORDER_FIELDS, ctx.body);
  final quantity = values['quantity'] as int;
  final item = await ctx.app.require_row('items', ctx.require_int('item_id'));
  if (item['status'] != 'available') {
    throw conflict('This item is not available');
  }
  final available =
      (item['quantity_total'] as int) -
      (item['quantity_reserved'] as int) -
      (item['quantity_sold'] as int);
  if (quantity > available) {
    throw field_error('quantity', 'Only $available left');
  }
  final held = await ctx.db.scalar(
    'SELECT COALESCE(SUM(quantity), 0) FROM orders WHERE buyer_id = ? AND item_id = ? '
    "AND status IN ('pending','approved','paid','released')",
    [buyer_id, item['id']],
  );
  if (held + quantity > (item['max_per_buyer'] as int)) {
    throw field_error(
      'quantity',
      'The limit is ${item['max_per_buyer']} per buyer',
    );
  }
  final price = item['price_centavos'] as int;
  final id = await ctx.db.insert('orders', {
    'buyer_id': buyer_id,
    'item_id': item['id'],
    'item_name': item['name'],
    'item_sku': item['sku'],
    'item_grade': item['grade'],
    'item_serial_number': item['serial_number'],
    'quantity': quantity,
    'unit_price_centavos': price,
    'total_centavos': price * quantity,
    'status': 'pending',
    'buyer_note': values['buyer_note'],
    'created_by': ctx.user_id,
    'created_at': ctx.app.now(),
    'updated_at': ctx.app.now(),
  });
  final code = ctx.app.make_code('ORD', id);
  await ctx.db.update('orders', id, {'code': code});
  await ctx.db.run(
    'UPDATE items SET quantity_reserved = quantity_reserved + ? WHERE id = ?',
    [quantity, item['id']],
  );
  await ctx.app.audit(ctx.user_id, 'create', 'order', id, to_status: 'pending');
  await ctx.app.notify_admins(
    'New Reservation',
    '$code is waiting for review',
    'order',
    id,
  );
  return Reply.json({'id': id, 'code': code}, 201);
}

Future<void> _return_stock(App app, Row order) async {
  await app.db.run(
    'UPDATE items SET quantity_reserved = quantity_reserved - ? WHERE id = ?',
    [order['quantity'], order['item_id']],
  );
}

Future<void> _close_linked_work(App app, int? actor_id, int order_id) async {
  const CLOSERS = {
    'visit': ('visits', "('pending','scheduled','not_home')"),
    'ticket': ('tickets', "('pending','waiting','skipped')"),
  };
  for (final entry in CLOSERS.entries) {
    final (table, statuses) = entry.value;
    for (final row in await app.db.query(
      'SELECT id, status FROM $table WHERE order_id = ? AND status IN $statuses',
      [order_id],
    )) {
      await app.db.update(table, row['id'] as int, {
        'status': 'cancelled',
        'status_reason': 'The order was closed',
        'updated_at': app.now(),
      });
      await app.audit(
        actor_id,
        'cancel',
        entry.key,
        row['id'] as int,
        from_status: row['status'] as String,
        to_status: 'cancelled',
      );
    }
  }
}

Future<String> hold_deadline(App app) async => app
    .clock()
    .add(Duration(days: await app.int_setting('order_hold_days')))
    .toIso8601String();

Future<Object?> act_on_order(Context ctx) async {
  final order = await order_with_totals(ctx.app, ctx.id);
  if (ctx.role == Role.payer && order['buyer_id'] != ctx.user_id) {
    throw not_found();
  }
  final status = order['status'] as String;
  final transition = require_transition(
    ctx,
    ORDER_FLOW,
    ctx.params['action']!,
    status,
  );
  final reason = read_reason(ctx, transition);
  final changes = <String, Object?>{
    'status': transition.to,
    'status_reason': reason,
    'updated_at': ctx.app.now(),
  };
  switch (transition.action) {
    case 'approve':
      changes.addAll({
        'reviewed_by': ctx.user_id,
        'reviewed_at': ctx.app.now(),
        'hold_expires_at': await hold_deadline(ctx.app),
      });
    case 'reject':
      changes.addAll({
        'reviewed_by': ctx.user_id,
        'reviewed_at': ctx.app.now(),
      });
      await _return_stock(ctx.app, order);
    case 'cancel':
      if (order['paid_centavos'] != 0 || order['pending_centavos'] != 0) {
        throw conflict(
          'This order has payments. An admin must reject or void them first',
        );
      }
      if (await ctx.db.scalar(
            "SELECT COUNT(*) FROM visits WHERE order_id = ? AND status = 'on_the_way'",
            [ctx.id],
          ) >
          0) {
        throw conflict('A collector is on the way for this order');
      }
      await _return_stock(ctx.app, order);
    case 'release':
      changes.addAll({
        'released_by': ctx.user_id,
        'released_at': ctx.app.now(),
        'received_by_name': ctx.require_text(
          'received_by_name',
          'Received By',
          120,
        ),
      });
      await ctx.db.run(
        'UPDATE items SET quantity_reserved = quantity_reserved - ?, '
        'quantity_sold = quantity_sold + ? WHERE id = ?',
        [order['quantity'], order['quantity'], order['item_id']],
      );
  }
  await ctx.db.update('orders', ctx.id, changes);
  if (transition.to == 'rejected' || transition.to == 'cancelled') {
    await _close_linked_work(ctx.app, ctx.user_id, ctx.id);
  }
  await ctx.app.audit(
    ctx.user_id,
    transition.action,
    'order',
    ctx.id,
    from_status: status,
    to_status: transition.to,
    details: reason == null ? null : {'reason': reason},
  );
  await ctx.app.notify(
    order['buyer_id'] as int,
    'Order ${label_of(transition.to)}',
    '${order['code']}${reason == null ? '' : ': $reason'}',
    'order',
    ctx.id,
  );
  return await get_order(ctx);
}

Future<void> expire_orders(App app) async {
  final expired = await app.db.query(
    'SELECT o.* FROM orders o WHERE o.status = \'approved\' AND o.hold_expires_at < ? '
    'AND $_PAID = 0 AND $_PENDING = 0 AND NOT EXISTS (SELECT 1 FROM visits v '
    "WHERE v.order_id = o.id AND v.status IN ('scheduled','on_the_way'))",
    [app.now()],
  );
  for (final order in expired) {
    final id = order['id'] as int;
    await app.db.update('orders', id, {
      'status': 'expired',
      'updated_at': app.now(),
    });
    await _return_stock(app, order);
    await _close_linked_work(app, null, id);
    await app.audit(
      null,
      'expire',
      'order',
      id,
      from_status: 'approved',
      to_status: 'expired',
    );
    await app.notify(
      order['buyer_id'] as int,
      'Order Expired',
      '${order['code']} was not paid in time',
      'order',
      id,
    );
  }
}
