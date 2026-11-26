import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import '../collection/my_slot_screen.dart';
import '../listing/item_buyers_screen.dart';
import '../listing/my_listing_screen.dart';
import '../listing/post_item_screen.dart';

class MyShopScreen extends StatelessWidget {
  const MyShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final listings = state.shop;
    final preview = listings.take(4).toList();
    final with_buyers = listings.where((l) => l.buyer_count > 0).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Shop'),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          100,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: '${state.active_count}',
                  label: 'Active listings',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: '${state.buyer_total}',
                  label: 'Buyers',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: format_compact_php(state.sales_total),
                  label: 'Sales',
                  highlight: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (with_buyers.isNotEmpty)
            AppCard(
              color: scheme.secondaryContainer,
              border_color: AppColors.accent.withAlpha(140),
              on_tap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ItemBuyersScreen(listing: with_buyers.first),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accent,
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      color: AppColors.ink,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${state.buyer_total} new buyers availed your items',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Confirm payment and chat to arrange',
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'View >',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'My listings',
            action_label: 'See all',
            on_action: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AllListingsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          for (final listing in preview) ...[
            ListingRow(listing: listing),
            const SizedBox(height: 12),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PostItemScreen()),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Post item'),
      ),
    );
  }
}

class AllListingsScreen extends StatelessWidget {
  const AllListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('My listings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          28,
        ),
        children: [
          for (final listing in state.shop) ...[
            ListingRow(listing: listing),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class ListingRow extends StatelessWidget {
  const ListingRow({super.key, required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.for_denomination(listing.denomination);
    final sub = listing.status == ListingStatus.sold
        ? 'Completed'
        : listing.status == ListingStatus.draft
            ? 'Not posted'
            : '${listing.buyer_count} ${listing.buyer_count == 1 ? 'buyer' : 'buyers'}';
    return AppCard(
      padding: const EdgeInsets.all(12),
      on_tap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => MyListingScreen(listing_id: listing.id)),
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
                  '${listing.denomination} - ${listing.title}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  format_php(listing.price),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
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
