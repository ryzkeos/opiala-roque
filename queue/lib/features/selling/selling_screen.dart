import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/format/line_labels.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/chip_row.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fit_button.dart';
import '../../core/widgets/item_photo.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';
import 'item_queue_screen.dart';
import 'seller_parts.dart';

int _line_rank(OwnerLine line) {
  if (line.reserved_name != null) return 2;
  final live = line.entries.where(
    (e) =>
        e.entry.status == EntryStatus.waiting ||
        e.entry.status == EntryStatus.turn,
  );
  if (live.isEmpty) return 3;
  return live.any((e) => e.entry.status == EntryStatus.turn) ? 0 : 1;
}

List<OwnerLine> _by_priority(List<OwnerLine> lines) {
  final ordered = List<OwnerLine>.of(lines);
  ordered.sort((a, b) {
    final rank = _line_rank(a).compareTo(_line_rank(b));
    return rank != 0 ? rank : lines.indexOf(a).compareTo(lines.indexOf(b));
  });
  return ordered;
}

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
        builder: (context, raw_lines, refresh) {
          final lines = _by_priority(raw_lines);
          final buyers = lines.fold<int>(0, (sum, line) => sum + line.live_count);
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
                    itemCount: lines.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return LabelText(
                          '${lines.length} ${lines.length == 1 ? 'Item' : 'Items'} For Sale  |  $buyers ${buyers == 1 ? 'Buyer' : 'Buyers'} In Line',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        );
                      }
                      return _SellingCard(
                        key: ValueKey(lines[index - 1].item.id),
                        line: lines[index - 1],
                        on_back: refresh,
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}

class _SellingCard extends StatelessWidget {
  const _SellingCard({super.key, required this.line, required this.on_back});

  final OwnerLine line;
  final Future<void> Function() on_back;

  Future<void> _open(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemQueueScreen(item_id: line.item.id),
      ),
    );
    await on_back();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = line.item;
    final front = front_entry(line);
    final reserved_name = line.reserved_name;
    final status_text = front != null
        ? 'Next: ${short_name(front.person_name)}'
        : reserved_name != null
        ? 'Reserved For ${short_name(reserved_name)}'
        : 'No Buyers Waiting';
    return AppCard(
      on_tap: () => _open(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ItemPhoto(
                item: item,
                side: PhotoSide.front,
                height: 76,
                width: 76,
                radius: 14,
                show_label: false,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      '${title_case(item.denomination)} ${item.year}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    LabelText(
                      item.is_swap ? 'For Swap' : format_price(item.price),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ChipRow(
                      children: [
                        StatusChip(
                          label: item.is_swap ? 'Swap' : 'Sale',
                          tone: ChipTone.info,
                        ),
                        StatusChip(
                          label: line_count_label(line.live_count),
                          tone: line.live_count == 0
                              ? ChipTone.neutral
                              : ChipTone.warning,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LabelText(
            status_text,
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          FitButton(
            label: front != null ? 'Serve Queue' : 'View Queue',
            icon: front != null
                ? Icons.how_to_reg_rounded
                : Icons.groups_outlined,
            outlined: front == null,
            on_pressed: () => _open(context),
          ),
        ],
      ),
    );
  }
}
