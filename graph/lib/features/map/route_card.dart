import 'package:flutter/material.dart';

import '../../core/geo/geo.dart';
import '../../core/routing/route_planner.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/justify_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/stat_tile.dart';

class RouteCard extends StatelessWidget {
  const RouteCard({
    super.key,
    required this.seller_name,
    required this.place_text,
    required this.item_count,
    required this.route,
    required this.on_clear,
  });

  final String seller_name;
  final String place_text;
  final int item_count;
  final RouteResult route;
  final VoidCallback on_clear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      seller_name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    LabelText(
                      place_text,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Clear',
                onPressed: on_clear,
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8, top: 4),
            child: JustifyRow(
              gap: 8,
              children: [
                StatTile(value: format_distance(route.meters), label: 'Distance'),
                StatTile(
                  value: format_minutes(route.minutes),
                  label: 'Est. Time',
                  highlight: true,
                ),
                StatTile(value: '$item_count', label: 'Items'),
              ],
            ),
          ),
          if (route.via.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, right: 8),
              child: LabelText(
                'Via ${route.via.join(', ')}',
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}
