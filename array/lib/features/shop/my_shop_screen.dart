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
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import '../listing/listing_labels.dart';
import '../listing/my_listing_screen.dart';
import '../listing/post_item_screen.dart';
import 'pending_orders_screen.dart';

class _ShopData {
  const _ShopData(this.stats, this.listings);

  final ShopStats stats;
  final List<Listing> listings;
}

class MyShopScreen extends StatelessWidget {
  const MyShopScreen({super.key});

  Future<_ShopData> _load(BuildContext context) async {
    final state = AppScope.read(context);
    final stats = await state.listings.shop_stats(state.user_id);
    final listings = await state.listings.by_seller(state.user_id);
    return _ShopData(stats, listings);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(appBar: AppBar(title: const Text('My Shop')),),
      body: DataLoader<_ShopData>(
        load: () => _load(context),
        builder: (context, data) {
          final stats = data.stats;
          final preview = data.listings.take(4).toList();
          return ListView(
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
                      value: '${stats.active}',
                      label: 'Active Listings',
                      on_tap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AllListingsScreen(
                            status: ListingStatus.active,
                            title: 'Active Listings',
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      value: '${stats.interested}',
                      label: 'Buyers',
                      on_tap: () => AppScope.read(context).go_to_tab(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      value: format_compact_amount(stats.sales_total),
                      label: 'Sales (PHP)',
                      highlight: true,
                      on_tap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AllListingsScreen(
                            status: ListingStatus.sold,
                            title: 'Sold Items',
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (stats.pending_orders > 0)
                AppCard(
                  color: scheme.secondaryContainer,
                  border_color: AppColors.accent.withAlpha(140),
                  on_tap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PendingOrdersScreen(),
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
                            MarqueeText(
                              '${stats.pending_orders} New ${stats.pending_orders == 1 ? 'Buyer' : 'Buyers'} Availed Your Items',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            MarqueeText(
                              'Confirm Payment and Chat to Arrange',
                              style: TextStyle(
                                fontSize: 13,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      LabelText(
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
                title: 'My Listings',
                action_label: data.listings.length > 4 ? 'See All' : null,
                on_action: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AllListingsScreen()),
                ),
              ),
              const SizedBox(height: 8),
              if (preview.isEmpty)
                EmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'No Listings Yet',
                  message: 'Post your first peso bill or coin to start selling.',
                  action_label: 'Post Item',
                  on_action: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PostItemScreen()),
                  ),
                )
              else
                for (final listing in preview) ...[
                  ListingRow(listing: listing),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PostItemScreen()),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const LabelText('Post Item'),
      ),
    );
  }
}

class AllListingsScreen extends StatelessWidget {
  const AllListingsScreen({super.key, this.status, this.title = 'My Listings'});

  final ListingStatus? status;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: MarqueeText(title)),
      body: DataLoader<List<Listing>>(
        load: () async {
          final state = AppScope.read(context);
          final all = await state.listings.by_seller(state.user_id);
          if (status == null) return all;
          return all.where((item) => item.status == status).toList();
        },
        builder: (context, items) {
          if (items.isEmpty) {
            return const Center(
              child: EmptyState(
                icon: Icons.storefront_outlined,
                title: 'Nothing Here Yet',
                message: 'Items matching this view show up here.',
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
                ListingRow(listing: listing),
                const SizedBox(height: 12),
              ],
            ],
          );
        },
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
                MarqueeText(
                  listing.headline,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                MarqueeText(
                  format_php(listing.price),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                LabelText(
                  listing_sub_label(listing),
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              StatusChip(
                label: listing_status_label(listing.status),
                tone: listing_status_tone(listing.status),
              ),
              if (listing.is_reserved && listing.status != ListingStatus.sold)
                const SizedBox(height: 4),
              ReservedChip(listing: listing),
            ],
          ),
        ],
      ),
    );
  }
}
