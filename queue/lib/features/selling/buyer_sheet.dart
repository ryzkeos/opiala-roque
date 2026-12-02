import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/format/line_labels.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/details_table.dart';
import '../../core/widgets/fit_button.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';
import 'seller_parts.dart';

Future<bool?> show_buyer_sheet(
  BuildContext context, {
  required OwnerLine line,
  required OwnerEntry entry,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.9,
    ),
    builder: (sheet) => BuyerSheet(line: line, entry: entry),
  );
}

class BuyerSheet extends StatefulWidget {
  const BuyerSheet({super.key, required this.line, required this.entry});

  final OwnerLine line;
  final OwnerEntry entry;

  @override
  State<BuyerSheet> createState() => _BuyerSheetState();
}

class _BuyerSheetState extends State<BuyerSheet> {
  bool _busy = false;

  bool get _can_serve {
    final front = front_entry(widget.line);
    return front != null &&
        front.entry.id == widget.entry.entry.id &&
        widget.entry.entry.status == EntryStatus.turn;
  }

  Future<void> _serve(bool approve) async {
    if (_busy) return;
    setState(() => _busy = true);
    final done = await serve_buyer(
      context,
      widget.line,
      widget.entry,
      approve: approve,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (done) Navigator.of(context).pop(true);
  }

  Future<void> _message() async {
    if (_busy) return;
    setState(() => _busy = true);
    await send_buyer_message(context, widget.line, widget.entry);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final entry = widget.entry;
    final item = widget.line.item;
    final status = entry.entry.status;
    final until = entry.entry.turn_until;
    final on_turn = status == EntryStatus.turn;
    final tone = on_turn
        ? ChipTone.success
        : status == EntryStatus.availed
        ? ChipTone.info
        : ChipTone.neutral;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.page_padding,
        0,
        AppTheme.page_padding,
        24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PersonAvatar(
                key: ValueKey('${entry.person_id}_${entry.person_avatar}'),
                entry: entry,
                size: 56,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      entry.person_name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        StatusChip(label: status_label(status), tone: tone),
                        if (_can_serve)
                          const StatusChip(
                            label: 'Now Serving',
                            tone: ChipTone.success,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LabelText(
            '${title_case(item.denomination)} ${item.year}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          DetailsTable(
            rows: [
              MapEntry(
                'Position',
                entry.position == null ? '-' : '${entry.position}',
              ),
              MapEntry('Joined', time_label(entry.entry.joined_at)),
              if (on_turn && until != null) MapEntry('Turn', time_left(until)),
              MapEntry(
                'Asking',
                item.is_swap ? 'For Swap' : format_price(item.price),
              ),
              if (entry.offer > 0 && !item.is_swap)
                MapEntry('Offer', format_php(entry.offer)),
            ],
          ),
          const SizedBox(height: 12),
          BuyerNote(item: item, entry: entry),
          const SizedBox(height: 16),
          if (_can_serve) ...[
            FitRow(
              children: [
                FitButton(
                  label: 'Approve',
                  icon: Icons.check_rounded,
                  busy: _busy,
                  on_pressed: _busy ? null : () => _serve(true),
                ),
                FitButton(
                  label: 'Reject',
                  icon: Icons.close_rounded,
                  outlined: true,
                  destructive: true,
                  busy: _busy,
                  on_pressed: _busy ? null : () => _serve(false),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ] else if (status == EntryStatus.waiting) ...[
            LabelText(
              'This buyer can be approved or rejected when it is their turn.',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
          ],
          FitButton(
            label: 'Message',
            icon: Icons.chat_bubble_outline_rounded,
            outlined: true,
            on_pressed: _busy ? null : _message,
          ),
        ],
      ),
    );
  }
}
