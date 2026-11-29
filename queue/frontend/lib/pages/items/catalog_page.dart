import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/async_view.dart';
import '../../components/common/layout.dart';
import '../../components/common/paged_list.dart';
import '../../components/common/photo_view.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';
import 'item_detail_page.dart';
import 'item_form_page.dart';
import '../../components/common/justify_row.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _signal = ReloadSignal();

  @override
  void dispose() {
    _signal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final is_admin = AppScope.of(context).role == Role.admin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (is_admin) ...[
          JustifyRow(
            justify: RowJustify.between,
            children: [
              AppButton(
                'Add Item',
                icon: 'plus',
                on_press: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ItemFormPage(),
                    ),
                  );
                  _signal.reload();
                },
              ),
            ],
          ),
          const SizedBox(height: Spacing.MD),
        ],
        PagedList(
          path: '/api/items',
          signal: _signal,
          statuses: is_admin ? ITEM_STATUSES : const [],
          empty_title: 'No Items',
          empty_body: 'Old banknotes and coins show up here',
          item_builder: (row_context, item, reload) => ListRow(
            leading: SizedBox.square(
              dimension: Sizes.CONTROL_HEIGHT,
              child: PhotoView(
                item['front_photo_id'] as int?,
                label: '${item['name']}',
                height: Sizes.CONTROL_HEIGHT,
              ),
            ),
            title: '${item['name']}',
            subtitle:
                '${item['sku']} | ${label_of(item['grade'] as String?)} | ${item['quantity_available']} left',
            value: format_money(item['price_centavos']),
            status: is_admin ? item['status'] as String : null,
            on_tap: () async {
              await Navigator.of(row_context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ItemDetailPage(item['id'] as int),
                ),
              );
              await reload();
            },
          ),
        ),
      ],
    );
  }
}
