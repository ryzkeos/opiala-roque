import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/data/slots.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chip_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/reserved_chip.dart';
import '../../core/widgets/status_chip.dart';
import '../listing/item_details_screen.dart';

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

  Future<List<Listing>> _load() async {
    final state = AppScope.read(context);
    final items = await state.listings.market(
      exclude_seller: state.user_id,
      slot: widget.slot.index,
      rare_only: _rare_only,
      condition: _condition,
    );
    return items;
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
                    title: const Text('Rare / Unique Only'),
                    value: _rare_only,
                    onChanged: (value) {
                      set_sheet(() => _rare_only = value);
                      setState(() => _visible = _page_size);
                    },
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Condition',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  ChipRow(
                    children: [
                      for (final option in <String?>[null, ...Slots.conditions])
                        ChoiceChip(
                          label: Text(option == null ? 'Any' : title_case(option)),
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
      body: DataLoader<List<Listing>>(
        load: _load,
        reload_key: (_rare_only, _condition),
        builder: (context, loaded) {
          final items = [...loaded];
          items.sort(
            (a, b) => _highest_first
                ? b.price.compareTo(a.price)
                : a.price.compareTo(b.price),
          );
          final shown = items.take(_visible).toList();
          return ListView(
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
                          MarqueeText(
                            widget.slot.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          LabelText(
                            '${items.length} ${items.length == 1 ? 'Listing' : 'Listings'} in This Slot',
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
                    child: LabelText(
                      _highest_first
                          ? 'Price: High to Low'
                          : 'Price: Low to High',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _highest_first = !_highest_first),
                    icon: const Icon(Icons.swap_vert_rounded, size: 18),
                    label: const LabelText('Sort'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (shown.isEmpty)
                const EmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'No Listings Here',
                  message: 'Nothing is for sale in this slot right now.',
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
                    child: const LabelText('Load More'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _listing_row(Listing listing, Color color) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(12),
      on_tap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ItemDetailsScreen(listing_id: listing.id),
        ),
      ),
      child: Row(
        children: [
          PhotoBox(
            color: color,
            width: 64,
            height: 64,
            radius: 12,
            photo: listing.front_photo,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  '${listing.title} - ${title_case(listing.condition)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                LabelText(
                  'Seller: ${short_name(listing.seller_name)}',
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                MarqueeText(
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (listing.is_rare)
                const StatusChip(label: 'Rare', tone: ChipTone.accent),
              if (listing.is_rare && listing.is_reserved)
                const SizedBox(height: 4),
              ReservedChip(listing: listing),
            ],
          ),
        ],
      ),
    );
  }
}
