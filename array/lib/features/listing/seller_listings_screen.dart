import 'package:flutter/material.dart';

import '../../core/data/models.dart';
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
import 'item_details_screen.dart';

class SellerListingsScreen extends StatelessWidget {
  const SellerListingsScreen({
    super.key,
    required this.seller_id,
    required this.seller_name,
  });

  final int seller_id;
  final String seller_name;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text("${short_name(seller_name)}'s listings")),
      body: DataLoader<List<Listing>>(
        load: () => AppScope.read(context).listings.active_by_seller(seller_id),
        builder: (context, items) {
          if (items.isEmpty) {
            return const Center(
              child: EmptyState(
                icon: Icons.storefront_outlined,
                title: 'No active listings',
                message: 'This seller has nothing for sale right now.',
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
                            Text(
                              listing.headline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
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
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (listing.is_rare)
                            const StatusChip(
                              label: 'Rare',
                              tone: ChipTone.accent,
                            ),
                          if (listing.is_rare && listing.is_reserved)
                            const SizedBox(height: 4),
                          ReservedChip(listing: listing),
                        ],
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
