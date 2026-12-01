import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/geo/geo.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/seller_sheet.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';

class SellersScreen extends StatefulWidget {
  const SellersScreen({super.key});

  @override
  State<SellersScreen> createState() => _SellersScreenState();
}

class _SellersScreenState extends State<SellersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = AppScope.read(context);
      if (state.sellers.isEmpty && !state.sellers_loading) {
        state.refresh_sellers();
      }
    });
  }

  double? _straight(AppState state, SellerPlace seller) {
    final from = state.start_point;
    if (from == null) return null;
    return distance_m(from.latitude, from.longitude, seller.lat, seller.lng);
  }

  Future<void> _open(AppState state, SellerPlace seller) async {
    final route_it = await show_seller_sheet(
      context,
      seller: seller,
      straight_m: _straight(state, seller),
      can_route: state.start_point != null,
    );
    if (route_it) state.go_to_tab(0);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final sellers = List<SellerPlace>.of(state.sellers);
    sellers.sort((a, b) {
      final da = _straight(state, a);
      final db = _straight(state, b);
      if (da != null && db != null) return da.compareTo(db);
      return a.owner_name.toLowerCase().compareTo(b.owner_name.toLowerCase());
    });
    Widget body;
    if (state.sellers_loading && sellers.isEmpty) {
      body = const Center(child: CircularProgressIndicator());
    } else if (state.sellers_error != null && sellers.isEmpty) {
      body = ListView(
        children: [
          EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Sellers Not Loaded',
            message: state.sellers_error!,
            action_label: 'Try Again',
            on_action: state.refresh_sellers,
          ),
        ],
      );
    } else if (sellers.isEmpty) {
      body = ListView(
        children: const [
          EmptyState(
            icon: Icons.storefront_outlined,
            title: 'No Sellers On The Map',
            message:
                'Sellers appear here after they set a meeting point and list an item in Peso Collector.',
          ),
        ],
      );
    } else {
      body = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              0,
              AppTheme.page_padding,
              10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: LabelText(
                    '${sellers.length} ${sellers.length == 1 ? 'Seller' : 'Sellers'}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                LabelText(
                  'Nearest First',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.page_padding,
                0,
                AppTheme.page_padding,
                24,
              ),
              itemCount: sellers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final seller = sellers[index];
                final straight = _straight(state, seller);
                return AppCard(
                  on_tap: () => _open(state, seller),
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
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            if (straight != null) ...[
                              const SizedBox(height: 4),
                              MarqueeText(
                                format_distance(straight),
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
                        label: '${seller.item_count} ${seller.item_count == 1 ? 'Item' : 'Items'}',
                        tone: ChipTone.accent,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sellers'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.sellers_loading ? null : state.refresh_sellers,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(onRefresh: state.refresh_sellers, child: body),
    );
  }
}
