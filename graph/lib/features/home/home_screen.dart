import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/geo/geo.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/seller_row.dart';
import '../../core/widgets/stat_tile.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final user = state.user;
    final ordered = state.sellers_by_distance();
    final items = ordered.fold<int>(0, (sum, s) => sum + s.item_count);
    final roads = state.roads;
    final footer = roads != null
        ? 'Local road map: ${roads.node_count} junctions and ${roads.edge_count} segments.'
        : (state.roads_loaded
              ? 'Roads load online when a path is found.'
              : 'Loading the local road map.');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.sellers_loading ? null : state.refresh_sellers,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refresh_sellers,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppTheme.page_padding,
            4,
            AppTheme.page_padding,
            28,
          ),
          children: [
            MarqueeText(
              user == null ? 'Hello' : 'Hello, ${short_name(user.full_name)}',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            LabelText(
              'Find The Nearest Collector By Road',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 18),
            _NearestCard(state: state),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    value: '${ordered.length}',
                    label: 'Sellers',
                    on_tap: () => state.go_to_tab(2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: StatTile(value: '$items', label: 'Items')),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    value: state.nearest_text,
                    label: 'Nearest',
                    highlight: true,
                    on_tap: () => state.go_to_tab(1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SectionHeader(
              title: 'Closest Sellers',
              action_label: ordered.length > 3 ? 'See All' : null,
              on_action: () => state.go_to_tab(2),
            ),
            const SizedBox(height: 8),
            if (state.sellers_loading && ordered.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (ordered.isEmpty)
              EmptyState(
                icon: state.sellers_error != null
                    ? Icons.error_outline_rounded
                    : Icons.storefront_outlined,
                title: state.sellers_error != null
                    ? 'Sellers Not Loaded'
                    : 'No Sellers Yet',
                message:
                    state.sellers_error ??
                    'Sellers appear after they set a meeting point and list an item.',
                action_label: state.sellers_error != null ? 'Try Again' : null,
                on_action: state.refresh_sellers,
              )
            else
              for (final seller in ordered.take(3)) ...[
                SellerRow(seller: seller),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 10),
            Text(
              footer,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _NearestCard extends StatelessWidget {
  const _NearestCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ordered = state.sellers_by_distance();
    if (ordered.isEmpty || state.start_point == null) {
      final no_start = state.start_point == null;
      final issue = no_start ? state.location_issue : null;
      return AppCard(
        on_tap: no_start ? state.fix_location : () => state.refresh_sellers(),
        child: Row(
          children: [
            Icon(
              issue != null
                  ? Icons.location_off_outlined
                  : no_start
                  ? Icons.my_location_rounded
                  : Icons.storefront_outlined,
              color: scheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LabelText(
                    issue?.title ??
                        (no_start ? 'Set A Start Point' : 'No Sellers Yet'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  LabelText(
                    issue?.hint ??
                        (no_start
                            ? 'Tap To Use Your Location'
                            : 'Pull Down To Refresh'),
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      );
    }
    final SellerPlace seller = ordered.first;
    final road = state.road_ranks[seller.owner_id];
    final meters = road?.meters ?? state.straight_to(seller) ?? 0;
    final detail = road != null
        ? 'By Road - Est. ${format_minutes(road.minutes)}'
        : 'Straight Line';
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabelText(
            'Nearest Seller',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          MarqueeText(
            seller.owner_name,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          LabelText(
            seller.place_text,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              format_distance(meters),
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ),
          LabelText(
            detail,
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          FitRow(
            actions: [
              FitAction(
                label: 'Details',
                icon: Icons.info_outline_rounded,
                outlined: true,
                on_pressed: () => open_seller_sheet(context, state, seller),
              ),
              FitAction(
                label: 'Find Path',
                icon: Icons.alt_route_rounded,
                on_pressed: () => state.request_route(seller.owner_id),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
