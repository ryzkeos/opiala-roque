import 'package:queue_shared/queue_shared.dart';

import '../app_core.dart';
import '../errors.dart';
import '../request.dart';
import '../database.dart';
import 'orders.dart';

const _SELECT =
    "k.*, b.first_name || ' ' || b.last_name AS buyer_name, "
    'b.code AS buyer_code, o.code AS order_code, '
    "s.first_name || ' ' || s.last_name AS collector_name";
const _FROM =
    'tickets k JOIN users b ON b.id = k.buyer_id '
    'LEFT JOIN orders o ON o.id = k.order_id '
    'LEFT JOIN users s ON s.id = k.served_by';

Future<List<QueueEntry>> _waiting(App app, String day) async => [
  for (final row in await app.db.query(
    "SELECT id, lane, number FROM tickets WHERE service_day = ? AND status = 'waiting'",
    [day],
  ))
    QueueEntry(row['id'] as int, row['lane'] as String, row['number'] as int),
];

Future<List<String>> _recent_lanes(App app, String day) async => [
  for (final row in await app.db.query(
    'SELECT lane FROM tickets WHERE service_day = ? AND first_called_at IS NOT NULL '
    'ORDER BY first_called_at DESC, id DESC LIMIT 20',
    [day],
  ))
    row['lane'] as String,
];

Future<int> _active_counters(App app, String day) async => await app.db.scalar(
  'SELECT COUNT(DISTINCT served_by) FROM tickets WHERE service_day = ? AND served_by IS NOT NULL',
  [day],
);

Future<List<Row>> _with_positions(App app, List<Row> rows) async {
  final day = await app.today();
  final order = serving_order(
    await _waiting(app, day),
    await _recent_lanes(app, day),
    await app.int_setting('priority_per_regular'),
  );
  final positions = {for (var i = 0; i < order.length; i++) order[i].id: i + 1};
  final minutes = await app.int_setting('average_service_minutes');
  final counters = await _active_counters(app, day);
  return [
    for (final row in rows)
      if (positions.containsKey(row['id']))
        {
          ...row,
          'position': positions[row['id']],
          'estimated_wait_minutes': estimate_wait_minutes(
            positions[row['id']]! - 1,
            minutes,
            counters,
          ),
        }
      else
        row,
  ];
}

Future<Row> _ticket(Context ctx, int id) async {
  final row = await ctx.db.first('SELECT $_SELECT FROM $_FROM WHERE k.id = ?', [
    id,
  ]);
  if (row == null ||
      (ctx.role == Role.payer && row['buyer_id'] != ctx.user_id)) {
    throw not_found('Ticket not found');
  }
  return row;
}

Future<Object?> list_tickets(Context ctx) async {
  final where = <String>[];
  final params = <Object?>[];
  if (ctx.role == Role.payer) {
    where.add('k.buyer_id = ?');
    params.add(ctx.user_id);
  }
  if (ctx.query['status'] != null) {
    where.add('k.status = ?');
    params.add(ctx.query['status']);
  }
  final day =
      ctx.query['service_day'] ??
      (ctx.role == Role.collector ? await ctx.app.today() : null);
  if (day != null) {
    where.add('k.service_day = ?');
    params.add(day);
  }
  final result = await paginate(
    ctx,
    select: _SELECT,
    from: _FROM,
    where: where,
    params: params,
    search_columns: ['k.label', "b.first_name || ' ' || b.last_name"],
    order_by: ctx.query['status'] == null ? 'k.id DESC' : 'k.id',
  );
  return {
    ...result,
    'items': await _with_positions(ctx.app, result['items'] as List<Row>),
  };
}

Future<Object?> get_ticket(Context ctx) async => {
  ...(await _with_positions(ctx.app, [await _ticket(ctx, ctx.id)])).first,
  'history': await ctx.app.history('ticket', ctx.id),
};

Future<int> _next_number(App app, String day, String lane) async =>
    await app.db.scalar(
      'SELECT COALESCE(MAX(number), 0) FROM tickets WHERE service_day = ? AND lane = ?',
      [day, lane],
    ) +
    1;

Future<Object?> create_ticket(Context ctx) async {
  final settings = await ctx.app.settings();
  if (settings['queue_open'] != true) {
    throw conflict('The queue is closed right now');
  }
  final buyer_id = await resolve_buyer_id(ctx);
  final values = validate_fields(TICKET_FIELDS, ctx.body);
  final purpose = values['purpose'] as String;
  final lane = values['lane'] as String;
  final order_id = ctx.optional_int('order_id');
  if (purpose != 'inquiry' && order_id == null) {
    throw field_error('order_id', 'Choose an order');
  }
  if (order_id != null) {
    final order = await order_with_totals(ctx.app, order_id);
    if (order['buyer_id'] != buyer_id) {
      throw field_error('order_id', 'Choose an order of this buyer');
    }
    if (purpose == 'pay_order' &&
        (order['status'] != 'approved' || order['balance_centavos'] == 0)) {
      throw field_error('order_id', 'This order has nothing to pay yet');
    }
    if (purpose == 'claim_item' && order['status'] != 'paid') {
      throw field_error('order_id', 'Only fully paid orders can be claimed');
    }
  }
  final day = await ctx.app.today();
  if (await ctx.db.scalar(
        'SELECT COUNT(*) FROM tickets WHERE buyer_id = ? AND service_day = ? '
        "AND status IN ('pending','waiting','called','serving','skipped')",
        [buyer_id, day],
      ) >
      0) {
    throw conflict('There is already an open queue number for today');
  }
  final issued = await ctx.db.scalar(
    "SELECT COUNT(*) FROM tickets WHERE service_day = ? AND status NOT IN ('rejected','cancelled')",
    [day],
  );
  if (issued >= (settings['daily_ticket_limit'] as int)) {
    throw conflict('All queue numbers for today are taken');
  }
  final number = await _next_number(ctx.app, day, lane);
  final is_approved = ctx.role == Role.admin;
  final label = ticket_label(lane, number);
  final id = await ctx.db.insert('tickets', {
    'service_day': day,
    'lane': lane,
    'number': number,
    'label': label,
    'buyer_id': buyer_id,
    'order_id': order_id,
    'purpose': purpose,
    'note': values['note'],
    'status': is_approved ? 'waiting' : 'pending',
    'reviewed_by': is_approved ? ctx.user_id : null,
    'reviewed_at': is_approved ? ctx.app.now() : null,
    'created_by': ctx.user_id,
    'created_at': ctx.app.now(),
    'updated_at': ctx.app.now(),
  });
  await ctx.app.audit(
    ctx.user_id,
    'create',
    'ticket',
    id,
    to_status: is_approved ? 'waiting' : 'pending',
  );
  if (!is_approved) {
    await ctx.app.notify_admins(
      'New Queue Request',
      '$label is waiting for review',
      'ticket',
      id,
    );
  }
  return Reply.json({'id': id, 'label': label}, 201);
}

Future<void> _apply(
  Context ctx,
  Row ticket,
  Transition transition,
  Map<String, Object?> extra,
  String? reason,
) async {
  final id = ticket['id'] as int;
  await ctx.db.update('tickets', id, {
    'status': transition.to,
    'status_reason': reason,
    'updated_at': ctx.app.now(),
    ...extra,
  });
  await ctx.app.audit(
    ctx.user_id,
    transition.action,
    'ticket',
    id,
    from_status: ticket['status'] as String,
    to_status: transition.to,
    details: reason == null ? null : {'reason': reason},
  );
}

Future<void> _require_free_counter(Context ctx) async {
  if (await ctx.db.scalar(
        "SELECT COUNT(*) FROM tickets WHERE served_by = ? AND status IN ('called','serving')",
        [ctx.user_id],
      ) >
      0) {
    throw conflict('Finish or skip your current ticket first');
  }
}

Future<Object?> call_next_ticket(Context ctx) async {
  final counter_name = ctx.require_text('counter_name', 'Counter Name', 40);
  await _require_free_counter(ctx);
  final day = await ctx.app.today();
  final next = pick_next_ticket(
    await _waiting(ctx.app, day),
    await _recent_lanes(ctx.app, day),
    await ctx.app.int_setting('priority_per_regular'),
  );
  if (next == null) throw conflict('No one is waiting');
  final ticket = await _ticket(ctx, next.id);
  await _apply(
    ctx,
    ticket,
    const Transition('call', ['waiting'], 'called', [Role.collector]),
    {
      'served_by': ctx.user_id,
      'counter_name': counter_name,
      'call_count': 1,
      'first_called_at': ctx.app.now(),
      'last_called_at': ctx.app.now(),
    },
    null,
  );
  await ctx.app.notify(
    ticket['buyer_id'] as int,
    'Your Number Is Called',
    '${ticket['label']}, go to $counter_name',
    'ticket',
    next.id,
  );
  return await _ticket(ctx, next.id);
}

Future<Object?> act_on_ticket(Context ctx) async {
  final ticket = await _ticket(ctx, ctx.id);
  final transition = require_transition(
    ctx,
    TICKET_FLOW,
    ctx.params['action']!,
    ticket['status'] as String,
  );
  final reason = read_reason(ctx, transition);
  final extra = <String, Object?>{};
  final is_own = ticket['served_by'] == ctx.user_id;
  if (ctx.role == Role.collector &&
      const [
        'recall',
        'serve',
        'finish',
        'skip',
        'no_show',
      ].contains(transition.action) &&
      !is_own) {
    throw forbidden('Another collector is handling this ticket');
  }
  if (const ['call', 'recall'].contains(transition.action)) {
    if (ticket['service_day'] != await ctx.app.today()) {
      throw conflict('This queue number is not for today');
    }
    final calls = ticket['call_count'] as int;
    if (calls >= await ctx.app.int_setting('max_calls_before_no_show')) {
      throw conflict('Call limit reached. Mark it as no show');
    }
    extra.addAll({'call_count': calls + 1, 'last_called_at': ctx.app.now()});
  }
  switch (transition.action) {
    case 'call':
      await _require_free_counter(ctx);
      extra.addAll({
        'served_by': ctx.user_id,
        'counter_name': ctx.require_text('counter_name', 'Counter Name', 40),
      });
    case 'approve':
      final lane = ctx.body['lane'] ?? ticket['lane'];
      if (!TICKET_LANES.contains(lane)) {
        throw field_error('lane', 'Choose from the list');
      }
      if (ticket['service_day'] != await ctx.app.today()) {
        throw conflict('This queue request is not for today');
      }
      if (lane != ticket['lane']) {
        final number = await _next_number(
          ctx.app,
          await ctx.app.today(),
          lane as String,
        );
        extra.addAll({
          'lane': lane,
          'number': number,
          'label': ticket_label(lane, number),
        });
      }
      extra.addAll({'reviewed_by': ctx.user_id, 'reviewed_at': ctx.app.now()});
    case 'reject':
      extra.addAll({'reviewed_by': ctx.user_id, 'reviewed_at': ctx.app.now()});
    case 'serve':
      extra['serving_at'] = ctx.app.now();
    case 'finish' || 'no_show':
      extra['finished_at'] = ctx.app.now();
  }
  await _apply(ctx, ticket, transition, extra, reason);
  if (transition.action != 'serve') {
    final label = extra['label'] ?? ticket['label'];
    await ctx.app.notify(
      ticket['buyer_id'] as int,
      'Queue ${label_of(transition.to)}',
      '$label${reason == null ? '' : ': $reason'}',
      'ticket',
      ctx.id,
    );
  }
  return await get_ticket(ctx);
}

Future<Object?> queue_board(Context ctx) async {
  final app = ctx.app;
  final day = await app.today();
  final settings = await app.settings();
  final waiting = await _waiting(app, day);
  final order = serving_order(
    waiting,
    await _recent_lanes(app, day),
    settings['priority_per_regular'] as int,
  );
  final mine = ctx.role != Role.payer
      ? null
      : await ctx.db.first(
          'SELECT $_SELECT FROM $_FROM WHERE k.buyer_id = ? AND k.service_day = ? '
          "AND k.status IN ('pending','waiting','called','serving','skipped')",
          [ctx.user_id, day],
        );
  return {
    'service_day': day,
    'queue_open': settings['queue_open'],
    'serving': await ctx.db.query(
      'SELECT label, counter_name, status FROM tickets WHERE service_day = ? '
      "AND status IN ('called','serving') ORDER BY last_called_at DESC",
      [day],
    ),
    'waiting_count': waiting.length,
    'up_next': [
      for (final entry in order.take(5)) ticket_label(entry.lane, entry.number),
    ],
    'new_ticket_wait_minutes': estimate_wait_minutes(
      waiting.length,
      settings['average_service_minutes'] as int,
      await _active_counters(app, day),
    ),
    'my_ticket': mine == null
        ? null
        : (await _with_positions(app, [mine])).first,
    'my_active': ctx.role != Role.collector
        ? null
        : await ctx.db.first(
            "SELECT $_SELECT FROM $_FROM WHERE k.served_by = ? AND k.status IN ('called','serving')",
            [ctx.user_id],
          ),
  };
}

Future<void> expire_tickets(App app) async {
  final stale = await app.db.query(
    'SELECT id, status FROM tickets WHERE service_day < ? '
    "AND status IN ('pending','waiting','called','serving','skipped')",
    [await app.today()],
  );
  for (final row in stale) {
    await app.db.update('tickets', row['id'] as int, {
      'status': 'expired',
      'updated_at': app.now(),
    });
    await app.audit(
      null,
      'expire',
      'ticket',
      row['id'] as int,
      from_status: row['status'] as String,
      to_status: 'expired',
    );
  }
}
