import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../components/common/app_button.dart';
import '../components/common/dynamic_form.dart';
import '../components/common/layout.dart';
import '../components/common/paged_list.dart';
import '../components/common/photo_view.dart';
import '../components/common/toast.dart';
import '../pages/queue/payment_form_page.dart';
import '../pages/queue/queue_forms.dart';
import '../state/app_scope.dart';
import 'record_config.dart';
import 'record_pages.dart';
import '../components/common/justify_row.dart';

List<Widget> record_extras(
  BuildContext context,
  RecordConfig config,
  Record record,
  Future<void> Function() reload,
) {
  final role = AppScope.of(context).role;
  switch (config.entity) {
    case 'user':
      return _user_extras(context, record, reload);
    case 'order':
      final status = record['status'];
      final open_balance =
          ((record['balance_centavos'] as int?) ?? 0) -
          ((record['pending_centavos'] as int?) ?? 0);
      final can_collect = status == 'approved' && open_balance > 0;
      return [
        JustifyRow(
          justify: RowJustify.between,
          children: [
            if (role == Role.collector && can_collect)
              AppButton(
                'Record Payment',
                short_label: 'Pay',
                icon: 'cash',
                on_press: () => open_payment_form(
                  context,
                  PaymentTarget(
                    order_id: record['id'] as int,
                    order_code: '${record['code']}',
                    buyer_name: '${record['buyer_name']}',
                    open_centavos: open_balance,
                  ),
                ).then((_) => reload()),
              ),
            if (can_collect)
              AppButton(
                'Request Visit',
                short_label: 'Visit',
                icon: 'map',
                tone: ButtonTone.secondary,
                on_press: () async {
                  if (await open_visit_form(context, record, open_balance)) {
                    await reload();
                  }
                },
              ),
            if (can_collect || status == 'paid')
              AppButton(
                'Get Queue Number',
                short_label: 'Queue',
                icon: 'ticket',
                tone: ButtonTone.secondary,
                on_press: () async {
                  if (await open_ticket_form(context, order: record)) {
                    await reload();
                  }
                },
              ),
          ],
        ),
        ..._payment_links(context, record, reload),
      ];
    case 'ticket':
    case 'visit':
      final is_visit = config.entity == 'visit';
      final can_record =
          role == Role.collector &&
          record['order_id'] != null &&
          (is_visit
              ? const ['scheduled', 'on_the_way'].contains(record['status'])
              : record['status'] == 'serving' &&
                    record['purpose'] == 'pay_order');
      return [
        JustifyRow(
          justify: RowJustify.between,
          children: [
            if (can_record)
              AppButton(
                'Record Payment',
                short_label: 'Pay',
                icon: 'cash',
                on_press: () async {
                  var open_centavos = record['balance_centavos'] as int?;
                  if (!is_visit) {
                    final order = (await AppScope.of(
                      context,
                    ).api.get('/api/orders/${record['order_id']}')).data;
                    open_centavos =
                        (order['balance_centavos'] as int) -
                        (order['pending_centavos'] as int);
                  }
                  if (!context.mounted) return;
                  await open_payment_form(
                    context,
                    PaymentTarget(
                      order_id: record['order_id'] as int,
                      order_code: '${record['order_code']}',
                      buyer_name: '${record['buyer_name']}',
                      open_centavos: open_centavos ?? 0,
                      visit_id: is_visit ? record['id'] as int : null,
                      ticket_id: is_visit ? null : record['id'] as int,
                    ),
                  );
                  await reload();
                },
              ),
          ],
        ),
      ];
    case 'payment':
      return _receipt(context, record);
    case 'remittance':
      return _payment_links(context, record, reload);
  }
  return const [];
}

List<Widget> _payment_links(
  BuildContext context,
  Record record,
  Future<void> Function() reload,
) {
  final payments = rows_of(record['payments']);
  return [
    if (payments.isNotEmpty) const SectionHead('Payments'),
    for (final payment in payments)
      ListRow(
        title: '${payment['receipt_number'] ?? payment['code']}',
        subtitle: format_date_time(payment['paid_at']),
        value: format_money(payment['amount_centavos']),
        status: payment['status'] as String?,
        on_tap: () async {
          await open_record(context, PAYMENTS, payment['id'] as int);
          await reload();
        },
      ),
  ];
}

List<Widget> _receipt(BuildContext context, Record record) {
  final shop = record['shop'] as Map? ?? const {};
  final proof_id = record['proof_upload_id'] as int?;
  final entries = rows_of(record['entries']);
  return [
    if (proof_id != null) ...[
      const SectionHead('Proof of Payment'),
      PhotoView(proof_id, label: 'Proof of Payment', height: 320),
    ],
    if (record['receipt_number'] != null) ...[
      const SectionHead('Acknowledgement Receipt'),
      DetailList([
        ('Shop', shop['shop_name']),
        ('Shop Address', shop['shop_address']),
        ('Shop Contact', shop['shop_contact']),
        ('Receipt Number', record['receipt_number']),
        ('Received From', record['received_from']),
        ('Amount', format_money(record['amount_centavos'])),
        for (final entry in entries)
          (
            'Balance After ${label_of(entry['entry_type'] as String?)}',
            format_money(entry['balance_after_centavos']),
          ),
      ]),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          format_text('This is not an official tax receipt'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
  ];
}

List<Widget> _user_extras(
  BuildContext context,
  Record record,
  Future<void> Function() reload,
) {
  final api = AppScope.of(context).api;
  final stats = record['stats'] as Map? ?? const {};
  final is_payer = record['role'] == 'payer';
  return [
    JustifyRow(
      justify: RowJustify.between,
      children: [
        AppButton(
          'Edit Details',
          short_label: 'Edit',
          icon: 'edit',
          tone: ButtonTone.secondary,
          on_press: () async {
            final is_saved = await show_form_modal(
              context,
              title: 'Edit Details',
              specs: [...PROFILE_FIELDS, if (!is_payer) ...STAFF_FIELDS],
              initial: record,
              submit_label: 'Save Changes',
              on_submit: (values) =>
                  api.put('/api/users/${record['id']}', values),
            );
            if (is_saved) await reload();
          },
        ),
        if (record['id'] != AppScope.of(context).user_id)
          AppButton(
            'Reset Password',
            short_label: 'Reset',
            tone: ButtonTone.secondary,
            on_press: () async {
              final is_saved = await show_form_modal(
                context,
                title: 'Reset Password',
                specs: const [
                  FieldSpec(
                    'password',
                    'Temporary Password',
                    kind: FieldKind.password,
                    required: true,
                    max_length: 128,
                  ),
                ],
                submit_label: 'Reset Password',
                on_submit: (values) => api.post(
                  '/api/users/${record['id']}/reset_password',
                  values,
                ),
              );
              if (is_saved && context.mounted) {
                show_toast(context, 'Password was reset');
              }
            },
          ),
      ],
    ),
    if (is_payer) ...[
      const SectionHead('Buyer Summary'),
      StatGrid([
        ('Open Orders', '${stats['open_orders'] ?? 0}', null),
        ('Total Paid', format_money(stats['total_paid_centavos'] ?? 0), null),
        ('Balance', format_money(stats['balance_centavos'] ?? 0), null),
        ('No Shows', '${stats['no_show_count'] ?? 0}', null),
      ]),
    ],
  ];
}
