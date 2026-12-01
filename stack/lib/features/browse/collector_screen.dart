import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/stack_format.dart';
import '../../core/navigation/stack_frame.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import 'frame_scaffold.dart';

class CollectorScreen extends StatelessWidget {
  const CollectorScreen({super.key, required this.frame});

  final CollectorFrame frame;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    return FrameScaffold(
      title: frame.title,
      body: AsyncView<Collection>(
        reload_key: frame.user_id,
        load: (refresh) => state.repository.collection(frame.user_id, refresh),
        builder: (context, data, refresh) {
          final collector = data.collector;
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
                    UserAvatar(name: collector.full_name, size: 56),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MarqueeText(
                            collector.full_name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          LabelText(
                            'Member since ${date_full(collector.member_since)}',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        value: '${collector.filled_cells}/${collector.total_cells}',
                        label: 'Cells',
                        highlight: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatTile(value: '${collector.listed}', label: 'Listed'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatTile(value: '${collector.sold}', label: 'Sold'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatTile(value: '${collector.rare}', label: 'Rare'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const SectionHeader(title: 'Slots'),
                const SizedBox(height: 10),
                for (final slot in data.slots) ...[
                  _SlotRow(user_id: collector.id, slot: slot),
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

class _SlotRow extends StatelessWidget {
  const _SlotRow({required this.user_id, required this.slot});

  final int user_id;
  final SlotSummary slot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final nav = AppScope.read(context).nav;
    final color = AppColors.for_denomination(slot.denomination);
    return AppCard(
      on_tap: () => nav.open(
        SlotFrame(user_id: user_id, slot_index: slot.slot_index, label: slot.title),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MarqueeText(
                  slot.title,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              LabelText(
                '${slot.filled}/${slot.cell_count}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (slot.listed > 0) ...[
                const SizedBox(width: 8),
                StatusChip(label: '${slot.listed} Listed', tone: ChipTone.info),
              ],
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: slot.progress,
              minHeight: 6,
              backgroundColor: scheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ],
      ),
    );
  }
}
