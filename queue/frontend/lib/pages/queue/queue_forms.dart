import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/dynamic_form.dart';
import '../../components/common/paged_list.dart';
import '../../components/common/toast.dart';
import '../../resources/record_config.dart';
import '../../state/app_scope.dart';

Future<Record?> pick_buyer(BuildContext context) => show_record_picker(
  context,
  title: 'Choose a Buyer',
  path: '/api/users',
  query: const {'role': 'payer', 'status': 'active'},
  describe: (row) => (full_name(row), '${row['code']} | ${row['mobile']}'),
);

Future<bool> open_ticket_form(BuildContext context, {Record? order}) async {
  final session = AppScope.of(context);
  int? buyer_id = order?['buyer_id'] as int?;
  if (session.role != Role.payer && buyer_id == null) {
    final buyer = await pick_buyer(context);
    if (buyer == null || !context.mounted) return false;
    buyer_id = buyer['id'] as int;
  }
  var orders = <Record>[if (order != null) order];
  if (order == null) {
    final reply = await session.api.get('/api/orders', {
      'page_size': '100',
      if (buyer_id != null) 'buyer_id': '$buyer_id',
    });
    orders = rows_of(reply.data['items'])
        .where((o) => const ['approved', 'paid'].contains(o['status']))
        .toList();
  }
  if (!context.mounted) return false;
  final labels = {
    for (final o in orders) '${o['id']}': '${o['code']} | ${o['item_name']}',
  };
  final is_saved = await show_form_modal(
    context,
    title: 'Get Queue Number',
    submit_label: 'Get Number',
    specs: [
      ...TICKET_FIELDS,
      if (labels.isNotEmpty)
        FieldSpec(
          'order_id',
          'Order',
          kind: FieldKind.choice,
          options: labels.keys.toList(),
        ),
    ],
    initial: {
      'lane': 'regular',
      'purpose': order == null
          ? 'inquiry'
          : order['status'] == 'paid'
          ? 'claim_item'
          : 'pay_order',
      if (order != null) 'order_id': '${order['id']}',
    },
    option_labels: {'order_id': labels},
    on_submit: (values) => session.api.post('/api/tickets', {
      ...values,
      'order_id': values['order_id'] == null
          ? null
          : int.parse('${values['order_id']}'),
      if (buyer_id != null) 'buyer_id': buyer_id,
    }),
  );
  if (is_saved && context.mounted) {
    show_toast(context, 'Queue number requested');
  }
  return is_saved;
}

Future<bool> open_visit_form(
  BuildContext context,
  Record order,
  int open_centavos,
) async {
  final session = AppScope.of(context);
  final is_admin = session.role == Role.admin;
  var collectors = <String, String>{};
  if (is_admin) {
    final reply = await session.api.get('/api/users', {
      'role': 'collector',
      'status': 'active',
      'page_size': '100',
    });
    collectors = {
      for (final c in rows_of(reply.data['items'])) '${c['id']}': full_name(c),
    };
  }
  if (!context.mounted) return false;
  final is_saved = await show_form_modal(
    context,
    title: 'Request Visit',
    submit_label: 'Request Visit',
    specs: [
      ...VISIT_FIELDS,
      if (is_admin)
        FieldSpec(
          'collector_id',
          'Collector',
          kind: FieldKind.choice,
          required: true,
          options: collectors.keys.toList(),
        ),
    ],
    initial: {'expected_centavos': open_centavos, 'time_window': 'any_time'},
    option_labels: {'collector_id': collectors},
    on_submit: (values) => session.api.post('/api/visits', {
      ...values,
      'order_id': order['id'],
      if (is_admin) 'collector_id': int.parse('${values['collector_id']}'),
    }),
  );
  if (is_saved && context.mounted) show_toast(context, 'Visit saved');
  return is_saved;
}
