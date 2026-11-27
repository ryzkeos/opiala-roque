import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/async_view.dart';
import '../../components/common/dynamic_form.dart';
import '../../components/common/layout.dart';
import '../../components/common/paged_list.dart';
import '../../components/common/photo_view.dart';
import '../../components/common/toast.dart';
import '../../resources/record_config.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import '../queue/queue_forms.dart';
import 'item_form_page.dart';

class ItemDetailPage extends StatelessWidget {
  const ItemDetailPage(this.id, {super.key});
  final int id;

  Future<void> _reserve(
    BuildContext context,
    Record item,
    Future<void> Function() reload,
  ) async {
    final session = AppScope.of(context);
    int? buyer_id;
    if (session.role != Role.payer) {
      final buyer = await pick_buyer(context);
      if (buyer == null || !context.mounted) return;
      buyer_id = buyer['id'] as int;
    }
    final is_saved = await show_form_modal(
      context,
      title: 'Reserve Item',
      specs: ORDER_FIELDS,
      initial: const {'quantity': 1},
      submit_label: 'Send Reservation',
      on_submit: (values) => session.api.post('/api/orders', {
        ...values,
        'item_id': id,
        if (buyer_id != null) 'buyer_id': buyer_id,
      }),
    );
    if (!is_saved) return;
    if (context.mounted) {
      show_toast(context, 'Reservation sent for approval');
    }
    await reload();
  }

  @override
  Widget build(BuildContext context) => DetailScaffold(
    title: 'Item Details',
    children: [
      AsyncView(
        load: () => AppScope.of(context).api.get('/api/items/$id'),
        builder: (context, item, reload) {
          final is_admin = AppScope.of(context).role == Role.admin;
          final prices = rows_of(item['price_history']);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: PhotoView(
                      item['front_photo_id'] as int?,
                      label: 'Front Photo',
                    ),
                  ),
                  const SizedBox(width: Spacing.SM),
                  Expanded(
                    child: PhotoView(
                      item['back_photo_id'] as int?,
                      label: 'Back Photo',
                    ),
                  ),
                ],
              ),
              SectionHead(
                '${format_money(item['price_centavos'])}',
                trailing: StatusTag(item['status'] as String),
              ),
              Text(
                '${item['name']}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              DetailList([
                ('Item Code', item['sku']),
                ('Category', label_of(item['category'] as String?)),
                ('Country', item['country']),
                ('Face Value', item['denomination']),
                ('Year Issued', item['year_issued']),
                ('Series', item['series']),
                ('Serial Number', item['serial_number']),
                ('Mint Mark', item['mint_mark']),
                ('Material', item['material']),
                ('Grade', label_of(item['grade'] as String?)),
                ('Rarity', label_of(item['rarity'] as String?)),
                (
                  'Authenticity',
                  label_of(item['authenticity_status'] as String?),
                ),
                ('Certification', item['certification']),
                ('Condition Notes', item['condition_notes']),
                ('Description', item['description']),
                ('Available', item['quantity_available']),
                ('Limit per Buyer', item['max_per_buyer']),
                if (is_admin) ...[
                  ('Total Quantity', item['quantity_total']),
                  ('Reserved', item['quantity_reserved']),
                  ('Sold', item['quantity_sold']),
                  ('Source of Item', item['provenance']),
                  (
                    'Acquisition Cost',
                    item['acquisition_cost_centavos'] == null
                        ? null
                        : format_money(item['acquisition_cost_centavos']),
                  ),
                ],
              ]),
              ActionRow(
                children: [
                  AppButton(
                    'Reserve Item',
                    on_press:
                        item['status'] == 'available' &&
                            (item['quantity_available'] as int) > 0
                        ? () => _reserve(context, item, reload)
                        : null,
                  ),
                  if (is_admin)
                    AppButton(
                      'Edit Item',
                      icon: 'edit',
                      tone: ButtonTone.secondary,
                      on_press: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ItemFormPage(item: item),
                          ),
                        );
                        await reload();
                      },
                    ),
                ],
              ),
              const SectionHead('Price History'),
              TableWrapper(
                label: 'Price History',
                columns: const ['Date', 'Price'],
                numeric_columns: const {1},
                rows: [
                  for (final price in prices)
                    [
                      format_date(price['created_at']),
                      format_money(price['price_centavos']),
                    ],
                ],
              ),
            ],
          );
        },
      ),
    ],
  );
}
