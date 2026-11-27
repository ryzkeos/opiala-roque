import 'package:flutter/material.dart';

import '../../core/widgets/marquee_text.dart';
import '../../core/data/models.dart';
import '../../core/widgets/label_text.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/reserved_chip.dart';
import '../../core/widgets/status_chip.dart';
import '../listing/item_details_screen.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Wishlist')),
      body: DataLoader<List<Listing>>(
        load: () {
          final state = AppScope.read(context);
          return state.listings.saved_listings(state.user_id);
        },
        builder: (context, items) {
          if (items.isEmpty) {
            return const Center(
              child: EmptyState(
                icon: Icons.bookmark_border_rounded,
                title: 'Nothing Saved Yet',
                message: 'Tap the bookmark on an item to keep it here.',
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              4,
              AppTheme.page_padding,
              28,
            ),
            children: [
              for (final listing in items) ...[
                AppCard(
                  padding: const EdgeInsets.all(12),
                  on_tap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ItemDetailsScreen(listing_id: listing.id),
                    ),
                  ),
                  child: Row(
                    children: [
                      PhotoBox(
                        color: AppColors.for_denomination(listing.denomination),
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
                              listing.headline,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            LabelText(
                              short_name(listing.seller_name),
                              style: TextStyle(
                                fontSize: 13,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            MarqueeText(
                              format_php(listing.price),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: scheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (listing.status == ListingStatus.sold)
                        const StatusChip(label: 'Sold', tone: ChipTone.info),
                      ReservedChip(listing: listing),
                      IconButton(
                        tooltip: 'Remove',
                        onPressed: () {
                          final state = AppScope.read(context);
                          state.listings.toggle_saved(
                            state.user_id,
                            listing.id,
                          );
                        },
                        icon: const Icon(Icons.bookmark_remove_outlined),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }
}
