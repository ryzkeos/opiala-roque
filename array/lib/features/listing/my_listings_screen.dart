import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/reserved_chip.dart';
import '../../core/widgets/status_chip.dart';
import 'listing_labels.dart';
import 'my_listing_screen.dart';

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
          if (status == null) {
            return all
                .where((item) => item.status != ListingStatus.collected)
                .toList();
          }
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
                  listing.price_text,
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
                label: listing_status_label(listing),
                tone: listing_status_tone(listing),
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
