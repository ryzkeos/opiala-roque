import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import 'catalog_stats.dart';
import 'old_money_catalog.dart';

class CatalogHero extends StatelessWidget {
  const CatalogHero({
    super.key,
    required this.node,
    required this.facts,
    required this.done,
    required this.ready,
  });

  final CatalogNode node;
  final CatalogFacts facts;
  final bool done;
  final bool ready;

  Widget _pill(String label, Color fore, Color fill) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fore.withAlpha(70)),
      ),
      child: LabelText(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fore,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fore = scheme.onPrimary;
    final is_root = node.id == Catalog.root_id;
    final level = is_root
        ? 'Catalog'
        : (node.depth < Catalog.level_names.length
              ? Catalog.level_names[node.depth]
              : 'Item');
    final rarity = node.is_leaf ? node.rarity : facts.rarest;
    final years = node.is_leaf ? node.years : facts.span;
    final blurb = node.is_leaf ? node.note : node.blurb;
    final stats = <String>[
      if (years.isNotEmpty) years,
      if (node.is_leaf && node.material.isNotEmpty) node.material,
      if (!node.is_leaf) '${facts.total} Pieces',
    ];
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radius_card),
        child: LayoutBuilder(
          builder: (context, box) {
            final tall = box.maxHeight >= 190;
            final show_blurb = blurb.isNotEmpty && box.maxHeight >= 150;
            return Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        scheme.primary,
                        Color.lerp(scheme.primary, Colors.black, 0.45)!,
                      ],
                    ),
                  ),
                ),
                Positioned(
                  right: -18,
                  top: -12,
                  child: Icon(node.icon, size: 150, color: fore.withAlpha(34)),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _pill(level, fore, fore.withAlpha(36)),
                          if (!is_root) ...[
                            const SizedBox(width: 8),
                            _pill(
                              rarity.label,
                              fore,
                              scheme.secondary.withAlpha(90),
                            ),
                          ],
                        ],
                      ),
                      const Spacer(),
                      MarqueeText(
                        is_root ? 'Old Philippine Money' : node.title,
                        style: text.titleLarge?.copyWith(
                          color: fore,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (show_blurb) ...[
                        const SizedBox(height: 4),
                        Text(
                          blurb,
                          maxLines: tall ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: fore.withAlpha(220),
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      if (stats.isNotEmpty)
                        LabelText(
                          stats.join('  |  '),
                          style: TextStyle(
                            color: fore.withAlpha(235),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      const SizedBox(height: 8),
                      if (node.is_leaf)
                        Row(
                          children: [
                            Icon(
                              done
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 18,
                              color: scheme.secondary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: LabelText(
                                done ? 'Collected' : 'Not Yet Collected',
                                style: TextStyle(
                                  color: fore,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: ready ? facts.progress : 0,
                                  minHeight: 6,
                                  backgroundColor: fore.withAlpha(50),
                                  color: scheme.secondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            LabelText(
                              ready
                                  ? '${facts.collected} of ${facts.total}'
                                  : 'Loading',
                              style: TextStyle(
                                color: fore,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
