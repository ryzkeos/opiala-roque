import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/navigation/stack_frame.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/chip_row.dart';
import '../../core/widgets/item_photo.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';
import 'frame_scaffold.dart';

class SlotScreen extends StatelessWidget {
  const SlotScreen({super.key, required this.frame});

  final SlotFrame frame;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    return FrameScaffold(
      title: frame.title,
      body: AsyncView<SlotView>(
        reload_key: '${frame.user_id}|${frame.slot_index}',
        load: (refresh) =>
            state.repository.slot(frame.user_id, frame.slot_index, refresh),
        builder: (context, data, refresh) {
          final scheme = Theme.of(context).colorScheme;
          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppTheme.page_padding,
                4,
                AppTheme.page_padding,
                28,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: MarqueeText(
                        data.slot.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(width: 8),
                    LabelText(
                      '${data.slot.filled} of ${data.slot.cell_count} filled',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                for (final cell in data.cells) ...[
                  _CellRow(cell: cell, user_id: frame.user_id, slot_index: frame.slot_index),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CellRow extends StatelessWidget {
  const _CellRow({
    required this.cell,
    required this.user_id,
    required this.slot_index,
  });

  final Cell cell;
  final int user_id;
  final int slot_index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = cell.item;
    final number = cell.cell_index + 1;
    final label = cell.label.isEmpty ? 'Cell $number' : title_case(cell.label);
    if (item == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radius_card),
          border: Border.all(color: scheme.outline),
        ),
        child: Row(
          children: [
            Icon(Icons.crop_square_rounded, color: scheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: LabelText(
                '$number. $label',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            LabelText('Empty', style: TextStyle(color: scheme.onSurfaceVariant)),
          ],
        ),
      );
    }
    final nav = AppScope.read(context).nav;
    return AppCard(
      padding: const EdgeInsets.all(10),
      on_tap: () => nav.open(ItemFrame(item_id: item.id, label: item.headline)),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: ItemPhoto(
              item: item,
              side: PhotoSide.front,
              height: 64,
              width: 64,
              radius: 12,
              show_label: false,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  '$number. $label',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                LabelText(
                  '${item.year > 0 ? '${item.year}' : '-'} - ${title_case(item.condition.isEmpty ? '-' : item.condition)}',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                ChipRow(
                  children: [
                    StatusChip(
                      label: item.status_text,
                      tone: item.is_active ? ChipTone.info : ChipTone.neutral,
                    ),
                    if (item.is_rare)
                      const StatusChip(label: 'Rare', tone: ChipTone.accent),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
