import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/format/line_labels.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';

class SellingScreen extends StatelessWidget {
  const SellingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Selling')),
      body: AsyncView<List<OwnerLine>>(
        reload_key: state.refresh_tick,
        load: (_) => state.run((token) => state.client.owner_lines(token)),
        builder: (context, lines, refresh) {
          return RefreshIndicator(
            onRefresh: refresh,
            child: lines.isEmpty
                ? ListView(
                    children: const [
                      EmptyState(
                        icon: Icons.sell_outlined,
                        title: 'Nothing for Sale',
                        message:
                            'List an item in Peso Collector. Buyers lined up for it show here.',
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.page_padding,
                      4,
                      AppTheme.page_padding,
                      24,
                    ),
                    itemCount: lines.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _OwnerCard(line: lines[index]),
                  ),
          );
        },
      ),
    );
  }
}

class _OwnerCard extends StatelessWidget {
  const _OwnerCard({required this.line});

  final OwnerLine line;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = line.item;
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: MarqueeText(
                  '${title_case(item.denomination)} ${item.year}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: line_count_label(line.live_count),
                tone: line.live_count == 0 ? ChipTone.neutral : ChipTone.warning,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: LabelText(
              format_price(item.price),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: scheme.primary,
              ),
            ),
          ),
          for (final entry in line.entries) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 28,
                  child: LabelText(
                    entry.position == null ? '-' : '${entry.position}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                Expanded(child: LabelText(entry.person_name)),
                const SizedBox(width: 8),
                StatusChip(
                  label: status_label(entry.entry.status),
                  tone: entry.entry.status == EntryStatus.turn
                      ? ChipTone.success
                      : entry.entry.status == EntryStatus.availed
                      ? ChipTone.info
                      : ChipTone.neutral,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
