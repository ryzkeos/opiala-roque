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
import 'buyer_sheet.dart';
import 'seller_parts.dart';

class ItemQueueScreen extends StatelessWidget {
  const ItemQueueScreen({super.key, required this.item_id});

  final int item_id;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Item Queue')),
      body: AsyncView<List<OwnerLine>>(
        reload_key: state.refresh_tick,
        load: (_) => state.run((token) => state.client.owner_lines(token)),
        builder: (context, lines, refresh) {
          final matches = lines.where((line) => line.item.id == item_id);
          if (matches.isEmpty) {
            return const Center(
              child: EmptyState(
                icon: Icons.sell_outlined,
                title: 'Item Not Available',
                message: 'This item is no longer for sale.',
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: refresh,
            child: _QueueBody(line: matches.first, on_changed: refresh),
          );
        },
      ),
    );
  }
}

class _QueueBody extends StatelessWidget {
  const _QueueBody({required this.line, required this.on_changed});

  final OwnerLine line;
  final Future<void> Function() on_changed;

  Future<void> _open(BuildContext context, OwnerEntry entry) async {
    final state = AppScope.read(context);
    final changed = await show_buyer_sheet(context, line: line, entry: entry);
    if (changed == true) {
      state.refresh();
      await on_changed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = line.item;
    final front = front_entry(line);
    final live = live_entries(line);
    final waiting = live.where((e) => e.entry.id != front?.entry.id).toList();
    final availed = availed_entries(line);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.page_padding,
        4,
        AppTheme.page_padding,
        28,
      ),
      children: [
        AppCard(
          child: Row(
            children: [
              ItemPhoto(
                item: item,
                side: PhotoSide.front,
                height: 88,
                width: 88,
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
        ),
        const SizedBox(height: 14),
        if (front != null)
          _serve_card(context, front)
        else if (line.reserved_name != null)
          AppCard(
            child: Row(
              children: [
                Icon(Icons.lock_clock_outlined, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Reserved for ${short_name(line.reserved_name!)}. The line resumes when that order closes.',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(height: 1.35),
                  ),
                ),
              ],
            ),
          )
        else if (availed.isEmpty)
          const EmptyState(
            icon: Icons.groups_outlined,
            title: 'No Buyers Yet',
            message: 'Buyers who join the line for this item show up here.',
          ),
        if (waiting.isNotEmpty) ...[
          const SizedBox(height: 20),
          LabelText('Up Next', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final entry in waiting) ...[
            _BuyerRow(entry: entry, item: item, on_tap: () => _open(context, entry)),
            const SizedBox(height: 8),
          ],
        ],
        if (availed.isNotEmpty) ...[
          const SizedBox(height: 20),
          LabelText(
            'Approved Or Availed',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final entry in availed) ...[
            _BuyerRow(entry: entry, item: item, on_tap: () => _open(context, entry)),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  Widget _serve_card(BuildContext context, OwnerEntry front) {
    final scheme = Theme.of(context).colorScheme;
    final on_turn = front.entry.status == EntryStatus.turn;
    final until = front.entry.turn_until;
    return AppCard(
      color: scheme.primaryContainer,
      border_color: scheme.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: StatusChip(label: 'Next To Serve', tone: ChipTone.success),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              PersonAvatar(
                key: ValueKey('${front.person_id}_${front.person_avatar}'),
                entry: front,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      front.person_name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    LabelText(
                      on_turn
                          ? (until != null ? time_left(until) : 'Ready To Decide')
                          : 'Waiting To Confirm',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FitButton(
            label: 'Serve First In Line',
            icon: Icons.how_to_reg_rounded,
            on_pressed: () => _open(context, front),
          ),
        ],
      ),
    );
  }
}

class _BuyerRow extends StatelessWidget {
  const _BuyerRow({
    required this.entry,
    required this.item,
    required this.on_tap,
  });

  final OwnerEntry entry;
  final Item item;
  final VoidCallback on_tap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = entry.entry.status;
    final detail = <String>[
      if (entry.offer > 0 && !item.is_swap) format_php(entry.offer),
      if (entry.message.isNotEmpty) entry.message,
    ];
    return AppCard(
      on_tap: on_tap,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: LabelText(
              entry.position == null ? '-' : '${entry.position}',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          PersonAvatar(
            key: ValueKey('${entry.person_id}_${entry.person_avatar}'),
            entry: entry,
            size: 38,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  short_name(entry.person_name),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (detail.isNotEmpty)
                  LabelText(
                    detail.join('  |  '),
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          StatusChip(
            label: status_label(status),
            tone: status == EntryStatus.turn
                ? ChipTone.success
                : status == EntryStatus.availed
                ? ChipTone.info
                : ChipTone.neutral,
          ),
          Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
