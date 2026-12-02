import 'package:flutter/material.dart';

import '../../core/widgets/app_card.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import 'catalog_stats.dart';
import 'old_money_catalog.dart';

class CatalogRow extends StatelessWidget {
  const CatalogRow({
    super.key,
    required this.node,
    required this.ids,
    required this.on_open,
    this.on_toggle,
  });

  final CatalogNode node;
  final Set<String> ids;
  final VoidCallback on_open;
  final VoidCallback? on_toggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = node.is_leaf && ids.contains(node.id);
    String subtitle;
    Widget trailing;
    if (node.is_leaf) {
      final parts = <String>[
        if (node.years.isNotEmpty) node.years,
        if (node.material.isNotEmpty) node.material,
      ];
      subtitle = parts.isEmpty ? node.rarity.label : parts.join('  |  ');
      trailing = on_toggle == null
          ? const SizedBox.shrink()
          : IconButton(
              tooltip: done ? 'Unmark Collected' : 'Mark Collected',
              onPressed: on_toggle,
              icon: Icon(
                done
                    ? Icons.check_circle_rounded
                    : Icons.add_circle_outline_rounded,
                color: done ? scheme.primary : scheme.onSurfaceVariant,
              ),
            );
    } else {
      final facts = catalog_facts(node, ids);
      subtitle = [
        if (facts.span.isNotEmpty) facts.span,
        '${facts.total} Pieces',
      ].join('  |  ');
      trailing = SizedBox(
        width: 40,
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 38,
              height: 38,
              child: CircularProgressIndicator(
                value: facts.progress,
                strokeWidth: 4,
                backgroundColor: scheme.primaryContainer,
              ),
            ),
            Text(
              '${(facts.progress * 100).round()}%',
              maxLines: 1,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      );
    }
    return AppCard(
      on_tap: on_open,
      color: done ? scheme.primaryContainer.withAlpha(120) : null,
      border_color: done ? scheme.primary.withAlpha(150) : null,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: done ? scheme.primary : scheme.primaryContainer,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              done ? Icons.check_rounded : node.icon,
              color: done ? scheme.onPrimary : scheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  node.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                LabelText(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
          if (!node.is_leaf)
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
