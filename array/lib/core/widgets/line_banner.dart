import 'package:flutter/material.dart';

import '../data/line_repository.dart';
import '../data/models.dart';
import '../format/format_utils.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'data_loader.dart';

class LineBanner extends StatelessWidget {
  const LineBanner({super.key, required this.listing_id});

  final int listing_id;

  @override
  Widget build(BuildContext context) {
    return DataLoader<LineSummary>(
      load: () => AppScope.read(context).lines.summary(listing_id),
      builder: (context, summary) {
        if (summary.length == 0) return const SizedBox.shrink();
        final scheme = Theme.of(context).colorScheme;
        final name = summary.front_name == null
            ? ''
            : short_name(summary.front_name!);
        final front = summary.front_status == LineStatus.turn
            ? '$name has the turn'
            : '$name is next';
        final people = summary.length == 1 ? '1 person' : '${summary.length} people';
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(AppTheme.radius_card),
              border: Border.all(color: scheme.outline),
            ),
            child: Row(
              children: [
                Icon(Icons.format_list_numbered, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$people in Line',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      if (name.isNotEmpty)
                        Text(
                          front,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
