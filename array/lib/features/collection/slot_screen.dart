import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/status_chip.dart';
import '../listing/item_details_screen.dart';
import 'slot_tile.dart';

class SlotScreen extends StatefulWidget {
  const SlotScreen({super.key, required this.slot});

  final CollectionSlot slot;

  @override
  State<SlotScreen> createState() => _SlotScreenState();
}

class _SlotScreenState extends State<SlotScreen> {
  static const int _page_size = 5;
  bool _highest_first = true;
  bool _rare_only = false;
  String? _condition;
  int _visible = _page_size;

  List<Listing> _items() {
    final all = MockData.listings_for_slot(widget.slot).where((l) {
      if (_rare_only && !l.is_rare) return false;
      if (_condition != null && l.condition != _condition) return false;
      return true;
    }).toList();
    all.sort(
      (a, b) => _highest_first ? b.price.compareTo(a.price) : a.price.compareTo(b.price),
    );
    return all;
  }

  void _open_filters() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet_context) {
        return StatefulBuilder(
          builder: (context, set_sheet) {
            final scheme = Theme.of(context).colorScheme;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Filter', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 14),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Rare / unique only'),
                    value: _rare_only,
                    onChanged: (value) {
                      set_sheet(() => _rare_only = value);
                      setState(() => _visible = _page_size);
                    },
                  ),
                  const SizedBox(height: 8),
                  const Text('Condition', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in [null, ...MockData.conditions])
                        ChoiceChip(
                          label: Text(option ?? 'Any'),
                          selected: _condition == option,
                          showCheckmark: false,
                          selectedColor: scheme.primaryContainer,
                          onSelected: (_) {
                            set_sheet(() => _condition = option);
                            setState(() => _visible = _page_size);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.of(sheet_context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.for_denomination(widget.slot.label);
    final items = _items();
    final shown = items.take(_visible).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text('Slot [${widget.slot.index}]'),
        actions: [
          IconButton(
            onPressed: _open_filters,
            icon: const Icon(Icons.filter_alt_outlined),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          28,
        ),
        children: [
          AppCard(
            color: scheme.primaryContainer,
            border_color: scheme.primary.withAlpha(90),
            child: Row(
              children: [
                PhotoBox(color: color, width: 56, height: 56, radius: 12),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slot_title(widget.slot),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${items.length} listings in this slot',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  _highest_first
                      ? 'Sorted: price, highest to lowest'
                      : 'Sorted: price, lowest to highest',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _highest_first = !_highest_first),
                icon: const Icon(Icons.swap_vert_rounded, size: 18),
                label: const Text('Sort'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'No listings in this slot yet.',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            )
          else
            for (final listing in shown) ...[
              _listing_row(listing, color),
              const SizedBox(height: 12),
            ],
          if (items.length > _visible)
            Center(
              child: TextButton(
                onPressed: () => setState(() => _visible += _page_size),
                child: const Text('Load more...'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _listing_row(Listing listing, Color color) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(12),
      on_tap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ItemDetailsScreen(listing: listing)),
      ),
      child: Row(
        children: [
          PhotoBox(color: color, width: 64, height: 64, radius: 12),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  'Seller: ${listing.seller_name}',
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                Text(
                  format_php(listing.price),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
          if (listing.is_rare)
            const StatusChip(label: 'Rare', tone: ChipTone.accent),
        ],
      ),
    );
  }
}
