import 'package:flutter/material.dart';

import '../../core/widgets/marquee_text.dart';
import '../../core/data/models.dart';
import '../../core/data/slots.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/section_header.dart';
import '../collection/slot_tile.dart';
import '../../core/widgets/reserved_chip.dart';
import '../../core/widgets/status_chip.dart';
import 'item_details_screen.dart';

class _Showcase {
  const _Showcase(this.cells, this.listed);

  final Map<int, Listing> cells;
  final List<Listing> listed;
}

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
      appBar: AppBar(
        title: MarqueeText("${short_name(seller_name)}'s Profile"),
      ),
      body: DataLoader<_Showcase>(
        load: () async {
          final state = AppScope.read(context);
          final cells = await state.listings.own_cells(seller_id);
          final listed = await state.listings.active_by_seller(seller_id);
          return _Showcase(cells, listed);
        },
        builder: (context, data) {
          final items = data.listed;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              4,
              AppTheme.page_padding,
              28,
            ),
            children: [
              const SectionHeader(title: 'Collection'),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                itemCount: Slots.all.length,
                itemBuilder: (context, i) {
                  final slot = Slots.all[i];
                  var filled = 0;
                  String? photo;
                  for (var c = 0; c < slot.cell_count; c++) {
                    final item = data.cells[Slots.cell_key(slot.index, c)];
                    if (item == null) continue;
                    filled++;
                    photo ??= item.front_photo;
                  }
                  return SlotTile(
                    slot: slot,
                    empty: filled == 0,
                    photo: photo,
                    subtitle: filled == 0
                        ? 'Nothing Yet'
                        : '$filled/${slot.cell_count} Filled',
                    on_tap: () {},
                  );
                },
              ),
              const SizedBox(height: 18),
              const SectionHeader(title: 'For Sale or Swap'),
              const SizedBox(height: 8),
              if (items.isEmpty)
                const EmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'Nothing Listed',
                  message: 'This collector has nothing for sale or swap right now.',
                ),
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
                            MarqueeText(
                              listing.price_text,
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
