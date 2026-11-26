import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/data/slots.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/dashed_border.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/status_chip.dart';
import '../listing/my_listing_screen.dart';
import '../listing/post_item_screen.dart';

class MySlotScreen extends StatefulWidget {
  const MySlotScreen({super.key, required this.slot});

  final CollectionSlot slot;

  @override
  State<MySlotScreen> createState() => _MySlotScreenState();
}

class _MySlotScreenState extends State<MySlotScreen> {
  bool _highest_first = true;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.for_denomination(widget.slot.label);
    return Scaffold(
      appBar: AppBar(title: Text('Slot [${widget.slot.index}]')),
      body: DataLoader<List<Listing>>(
        load: () {
          final state = AppScope.read(context);
          return state.listings.by_seller(
            state.user_id,
            slot: widget.slot.index,
          );
        },
        builder: (context, loaded) {
          final items = [...loaded];
          items.sort(
            (a, b) => _highest_first
                ? b.price.compareTo(a.price)
                : a.price.compareTo(b.price),
          );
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
                          Text(
                            widget.slot.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${items.length} of your items in this slot',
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
                    label: const Text('Sort'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final listing in items) ...[
                _row(listing, color),
                const SizedBox(height: 12),
              ],
              DashedBorder(
                color: scheme.primary.withAlpha(150),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            PostItemScreen(initial_slot: widget.slot.index),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 22),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_rounded, color: scheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Add item to this slot',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _row(Listing listing, Color color) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(12),
      on_tap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MyListingScreen(listing_id: listing.id),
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
                Text(
                  '${listing.title} - ${listing.condition}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  listing_sub_label(listing),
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
          StatusChip(
            label: listing_status_label(listing.status),
            tone: listing_status_tone(listing.status),
          ),
        ],
      ),
    );
  }
}

String listing_sub_label(Listing listing) {
  switch (listing.status) {
    case ListingStatus.sold:
      return 'Completed';
    case ListingStatus.draft:
      return 'Not posted';
    case ListingStatus.active:
      return '${listing.buyer_count} ${listing.buyer_count == 1 ? 'buyer' : 'buyers'}';
  }
}

String listing_status_label(ListingStatus status) {
  switch (status) {
    case ListingStatus.active:
      return 'Active';
    case ListingStatus.sold:
      return 'Sold';
    case ListingStatus.draft:
      return 'Draft';
  }
}

ChipTone listing_status_tone(ListingStatus status) {
  switch (status) {
    case ListingStatus.active:
      return ChipTone.success;
    case ListingStatus.sold:
      return ChipTone.info;
    case ListingStatus.draft:
      return ChipTone.neutral;
  }
}
