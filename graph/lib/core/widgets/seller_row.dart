import 'package:flutter/material.dart';

import '../data/models.dart';
import '../geo/geo.dart';
import '../state/app_state.dart';
import 'app_card.dart';
import 'label_text.dart';
import 'marquee_text.dart';
import 'seller_sheet.dart';
import 'status_chip.dart';
import 'user_avatar.dart';

Future<void> open_seller_sheet(
  BuildContext context,
  AppState state,
  SellerPlace seller,
) async {
  final route_it = await show_seller_sheet(
    context,
    seller: seller,
    straight_m: state.straight_to(seller),
    can_route: state.start_point != null,
  );
  if (route_it) state.request_route(seller.owner_id);
}

class SellerRow extends StatelessWidget {
  const SellerRow({super.key, required this.seller});

  final SellerPlace seller;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final road = state.road_ranks[seller.owner_id];
    final straight = state.straight_to(seller);
    String? detail;
    if (road != null) {
      detail =
          '${format_distance(road.meters)} by Road - ${format_minutes(road.minutes)}';
    } else if (straight != null) {
      detail = '${format_distance(straight)} Straight';
    }
    return AppCard(
      on_tap: () => open_seller_sheet(context, state, seller),
      child: Row(
        children: [
          UserAvatar(name: seller.owner_name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  seller.owner_name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                LabelText(
                  seller.place_text,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 4),
                  MarqueeText(
                    detail,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          StatusChip(
            label:
                '${seller.item_count} ${seller.item_count == 1 ? 'Item' : 'Items'}',
            tone: ChipTone.accent,
          ),
        ],
      ),
    );
  }
}
