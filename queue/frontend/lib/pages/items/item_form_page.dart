import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:queue_shared/queue_shared.dart';

import '../../components/common/app_button.dart';
import '../../components/common/dynamic_form.dart';
import '../../components/common/justify_row.dart';
import '../../components/common/layout.dart';
import '../../components/common/photo_view.dart';
import '../../components/common/toast.dart';
import '../../resources/record_config.dart';
import '../../state/app_scope.dart';
import '../../theme/tokens.dart';

class ItemFormPage extends StatefulWidget {
  const ItemFormPage({super.key, this.item});
  final Record? item;

  @override
  State<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends State<ItemFormPage> {
  late int? _front_id = widget.item?['front_photo_id'] as int?;
  late int? _back_id = widget.item?['back_photo_id'] as int?;

  Future<void> _choose(bool is_front) async {
    final api = AppScope.of(context).api;
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (file == null) return;
    final id = await api.upload(await file.readAsBytes(), 'item_photo');
    if (!mounted) return;
    setState(() => is_front ? _front_id = id : _back_id = id);
  }

  Widget _photo(String label, int? upload_id, bool is_front) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PhotoView(upload_id, label: label, height: 120),
      JustifyRow(
        justify: RowJustify.between,
        children: [
          AppButton(
            label,
            tone: ButtonTone.secondary,
            on_press: () => _choose(is_front),
          ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return DetailScaffold(
      title: item == null ? 'Add Item' : 'Edit Item',
      children: [
        DynamicForm(
          specs: ITEM_FIELDS,
          initial:
              item ??
              const {
                'category': 'banknote',
                'country': 'Philippines',
                'authenticity_status': 'unverified',
                'status': 'draft',
                'quantity_total': 1,
                'max_per_buyer': 1,
              },
          footer: [
            CardGrid(
              min_width: Sizes.PHOTO_BASIS,
              children: [
                _photo('Front Photo', _front_id, true),
                _photo('Back Photo', _back_id, false),
              ],
            ),
          ],
          submit_label: 'Save Item',
          on_submit: (values) async {
            final api = AppScope.of(context).api;
            final body = {
              ...values,
              'front_photo_id': _front_id,
              'back_photo_id': _back_id,
            };
            if (item == null) {
              await api.post('/api/items', body);
            } else {
              await api.put('/api/items/${item['id']}', body);
            }
            if (!context.mounted) return;
            show_toast(context, 'Item saved');
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}
