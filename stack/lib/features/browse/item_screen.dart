import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/format/stack_format.dart';
import '../../core/navigation/stack_frame.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/chip_row.dart';
import '../../core/widgets/details_table.dart';
import '../../core/widgets/filter_pills.dart';
import '../../core/widgets/fit_button.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/item_photo.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';
import 'frame_scaffold.dart';

class ItemScreen extends StatefulWidget {
  const ItemScreen({super.key, required this.frame});

  final ItemFrame frame;

  @override
  State<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends State<ItemScreen> {
  PhotoSide _side = PhotoSide.front;

  Future<Item> _load(bool refresh) async {
    final state = AppScope.read(context);
    final item = await state.repository.item(widget.frame.item_id, refresh);
    state.nav.viewed(
      RecentItem(
        item_id: item.id,
        label: item.headline,
        owner_name: item.owner_name,
      ),
    );
    return item;
  }

  @override
  Widget build(BuildContext context) {
    final nav = AppScope.read(context).nav;
    return FrameScaffold(
      title: widget.frame.title,
      body: AsyncView<Item>(
        reload_key: widget.frame.item_id,
        load: _load,
        builder: (context, item, refresh) {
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
                ItemPhoto(item: item, side: _side, height: 220, radius: 18),
                const SizedBox(height: 10),
                FilterPills(
                  labels: const ['Front', 'Back'],
                  selected: _side == PhotoSide.front ? 0 : 1,
                  on_selected: (index) => setState(
                    () => _side = index == 0 ? PhotoSide.front : PhotoSide.back,
                  ),
                ),
                const SizedBox(height: 14),
                MarqueeText(
                  item.headline,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                MarqueeText(
                  item.price_text,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                ChipRow(
                  children: [
                    StatusChip(
                      label: item.status_text,
                      tone: item.is_active ? ChipTone.info : ChipTone.neutral,
                    ),
                    if (item.is_rare)
                      const StatusChip(label: 'Rare / Unique', tone: ChipTone.accent),
                    if (item.is_swap)
                      const StatusChip(label: 'Swap', tone: ChipTone.success),
                  ],
                ),
                const SizedBox(height: 16),
                DetailsTable(
                  rows: [
                    MapEntry('Denomination', title_case(item.denomination)),
                    MapEntry('Series', or_dash(item.series)),
                    MapEntry('Year', item.year > 0 ? '${item.year}' : '-'),
                    MapEntry('Condition', or_dash(title_case(item.condition))),
                    MapEntry('Cell', '${item.cell_index + 1}'),
                    MapEntry('Status', item.status_text),
                    MapEntry('Offer', item.is_swap ? 'Swap' : 'Sale'),
                    MapEntry('Price', item.price_text),
                    MapEntry('Rare', item.is_rare ? 'Yes' : 'No'),
                    MapEntry('Serial', or_dash(item.serial)),
                    MapEntry('Notes', or_dash(item.notes)),
                    MapEntry('Owner', or_dash(item.owner_name)),
                    MapEntry(
                      'In Line',
                      item.is_active ? count_label(item.line_length, 'person', 'people') : '-',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FitRow(
                  children: [
                    FitButton(
                      label: 'Collector',
                      icon: Icons.person_outline_rounded,
                      outlined: true,
                      on_pressed: () => nav.open(
                        CollectorFrame(
                          user_id: item.owner_id,
                          label: item.owner_name,
                        ),
                      ),
                    ),
                    FitButton(
                      label: 'Slot',
                      icon: Icons.grid_view_rounded,
                      on_pressed: () => nav.open(
                        SlotFrame(
                          user_id: item.owner_id,
                          slot_index: item.slot_index,
                          label: title_case(item.denomination),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
