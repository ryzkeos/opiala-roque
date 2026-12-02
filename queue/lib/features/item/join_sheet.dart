import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/fit_button.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';

class JoinRequest {
  const JoinRequest({this.message = '', this.offer = 0});

  final String message;
  final int offer;
}

Future<JoinRequest?> show_join_sheet(BuildContext context, Item item) {
  return showModalBottomSheet<JoinRequest>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => _JoinSheet(item: item),
  );
}

class _JoinSheet extends StatefulWidget {
  const _JoinSheet({required this.item});

  final Item item;

  @override
  State<_JoinSheet> createState() => _JoinSheetState();
}

class _JoinSheetState extends State<_JoinSheet> {
  final TextEditingController _message = TextEditingController();
  final TextEditingController _offer = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    _offer.dispose();
    super.dispose();
  }

  void _submit() {
    final offer = int.tryParse(_offer.text.trim()) ?? 0;
    Navigator.of(context).pop(
      JoinRequest(message: _message.text.trim(), offer: offer),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = widget.item;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppTheme.page_padding,
        0,
        AppTheme.page_padding,
        24 + inset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabelText(
            'Join The Line',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            'The seller sees your message and offer when it is your turn.',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: MarqueeText(
                  '${title_case(item.denomination)} ${item.year}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: item.is_swap ? 'Swap' : format_price(item.price),
                tone: ChipTone.info,
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _message,
            maxLength: 200,
            maxLines: 3,
            minLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: item.is_swap ? 'What You Offer To Swap' : 'Message',
              hintText: item.is_swap
                  ? 'Describe the piece you would swap'
                  : 'Say hello to the seller',
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          if (!item.is_swap) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _offer,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              decoration: InputDecoration(
                labelText: 'Your Offer In Pesos',
                hintText: 'Asking ${format_price(item.price)}. Optional',
                prefixText: 'PHP ',
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FitRow(
            children: [
              FitButton(
                label: 'Cancel',
                icon: Icons.close_rounded,
                outlined: true,
                on_pressed: () => Navigator.of(context).pop(),
              ),
              FitButton(
                label: 'Join Line',
                icon: Icons.group_add_outlined,
                on_pressed: _submit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
