import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chip_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';
import 'catalog_stats.dart';
import 'old_money_catalog.dart';

ChipTone rarity_tone(Rarity rarity) {
  switch (rarity) {
    case Rarity.common:
      return ChipTone.neutral;
    case Rarity.scarce:
      return ChipTone.info;
    case Rarity.rare:
      return ChipTone.warning;
    case Rarity.very_rare:
      return ChipTone.danger;
  }
}

Color rarity_color(BuildContext context, Rarity rarity) {
  switch (rarity) {
    case Rarity.common:
      return Theme.of(context).colorScheme.onSurfaceVariant;
    case Rarity.scarce:
      return AppColors.info;
    case Rarity.rare:
      return AppColors.warning;
    case Rarity.very_rare:
      return AppColors.danger;
  }
}

class RarityBar extends StatelessWidget {
  const RarityBar({super.key, required this.counts, this.height = 8});

  final RarityCounts counts;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (counts.total == 0) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: scheme.outline,
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            for (final rarity in Rarity.values)
              if (counts.of(rarity) > 0)
                Expanded(
                  flex: counts.of(rarity),
                  child: ColoredBox(
                    color: rarity_color(context, rarity).withAlpha(
                      rarity == Rarity.common ? 120 : 255,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class RarityLegend extends StatelessWidget {
  const RarityLegend({super.key, required this.counts});

  final RarityCounts counts;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ChipRow(
      gap: 14,
      children: [
        for (final rarity in Rarity.values)
          if (counts.of(rarity) > 0)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: rarity_color(context, rarity),
                  ),
                ),
                const SizedBox(width: 6),
                LabelText(
                  '${rarity.label} ${counts.of(rarity)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
      ],
    );
  }
}

class CatalogCard extends StatelessWidget {
  const CatalogCard({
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
    return node.is_leaf ? _leaf(context) : _branch(context);
  }

  Widget _tile(BuildContext context, {required bool done}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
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
    );
  }

  Widget _leaf(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = ids.contains(node.id);
    final facts = <String>[
      if (node.years.isNotEmpty) node.years,
      if (node.material.isNotEmpty) node.material,
    ];
    return AppCard(
      on_tap: on_open,
      color: done ? scheme.primaryContainer.withAlpha(120) : null,
      border_color: done ? scheme.primary.withAlpha(150) : null,
      padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _tile(context, done: done),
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
                      facts.isEmpty ? node.rarity.label : facts.join('  |  '),
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (on_toggle != null)
                IconButton(
                  tooltip: done ? 'Unmark Collected' : 'Mark Collected',
                  onPressed: on_toggle,
                  icon: Icon(
                    done
                        ? Icons.check_circle_rounded
                        : Icons.add_circle_outline_rounded,
                    color: done ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                )
              else
                const SizedBox(width: 6),
            ],
          ),
          const SizedBox(height: 10),
          ChipRow(
            children: [
              StatusChip(
                label: done ? 'Collected' : 'Missing',
                tone: done ? ChipTone.success : ChipTone.neutral,
              ),
              StatusChip(
                label: node.rarity.label,
                tone: rarity_tone(node.rarity),
              ),
              if (node.status.isNotEmpty)
                StatusChip(label: node.status, tone: ChipTone.info),
            ],
          ),
          if (node.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                node.note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _branch(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final facts = catalog_facts(node, ids);
    final kind = child_kind(node);
    final kind_one = child_kind_one(node);
    final count = node.children.length;
    return AppCard(
      on_tap: on_open,
      color: facts.complete ? scheme.primaryContainer.withAlpha(120) : null,
      border_color: facts.complete ? scheme.primary.withAlpha(150) : null,
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _tile(context, done: facts.complete),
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
                      '${count == 1 ? '1 $kind_one' : '$count $kind'}  |  ${plural_of(facts.total, 'Piece', 'Pieces')}',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              LabelText(
                '${facts.collected}/${facts.total}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: facts.complete
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
          if (node.blurb.isNotEmpty) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                node.blurb,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: RarityBar(counts: facts.rarity),
          ),
          const SizedBox(height: 10),
          ChipRow(
            children: [
              if (facts.span.isNotEmpty)
                StatusChip(label: facts.span, tone: ChipTone.neutral),
              StatusChip(
                label: facts.complete
                    ? 'Complete'
                    : '${facts.missing} Missing',
                tone: facts.complete ? ChipTone.success : ChipTone.info,
              ),
              if (facts.hard_left > 0)
                StatusChip(
                  label: '${facts.hard_left} Hard Left',
                  tone: ChipTone.warning,
                ),
              StatusChip(
                label: 'Rarest ${facts.rarest.label}',
                tone: rarity_tone(facts.rarest),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(value: facts.progress, minHeight: 6),
            ),
          ),
        ],
      ),
    );
  }
}
