import 'package:flutter/material.dart';

import '../../core/navigation/catalog_navigator.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import 'old_money_catalog.dart';

void show_stack_sheet(BuildContext context, CatalogNavigator nav) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.86,
    ),
    builder: (sheet) => StackSheet(nav: nav),
  );
}

class StackSheet extends StatelessWidget {
  const StackSheet({super.key, required this.nav});

  final CatalogNavigator nav;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nav,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final back = nav.back_trail;
        final ahead = nav.forward_trail;
        void close() => Navigator.of(context).pop();
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.page_padding,
            0,
            AppTheme.page_padding,
            28,
          ),
          children: [
            SectionHeader(
              title: 'Stack',
              action_label: nav.depth > 1 || nav.can_forward ? 'Clear' : null,
              on_action: () {
                nav.reset();
                close();
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Every page you open is pushed on top. Prev pops the top page onto the forward stack, and Forward brings it back.',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: StatTile(value: '${nav.depth}', label: 'Back Size'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTile(
                    value: '${nav.forward_depth}',
                    label: 'Forward Size',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTile(
                    value: nav.current.depth < Catalog.level_names.length
                        ? Catalog.level_names[nav.current.depth]
                        : 'Item',
                    label: 'Peek',
                    highlight: true,
                  ),
                ),
              ],
            ),
            if (ahead.isNotEmpty) ...[
              const SizedBox(height: 20),
              const SectionHeader(title: 'Forward Stack'),
              const SizedBox(height: 8),
              for (var i = 0; i < ahead.length; i++) ...[
                _Row(
                  node: ahead[i],
                  number: i + 1,
                  chip: i == 0 ? 'Next' : null,
                  chip_tone: ChipTone.info,
                  dim: true,
                  on_tap: () {
                    nav.forward_to(ahead[i].id);
                    close();
                  },
                ),
                const SizedBox(height: 8),
              ],
            ],
            const SizedBox(height: 20),
            const SectionHeader(title: 'Back Stack'),
            const SizedBox(height: 8),
            for (var i = 0; i < back.length; i++) ...[
              _Row(
                node: back[i],
                number: back.length - i,
                chip: i == 0 ? 'Top' : null,
                chip_tone: ChipTone.success,
                highlight: i == 0,
                on_tap: () {
                  nav.back_to(back[i].id);
                  close();
                },
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.node,
    required this.number,
    required this.on_tap,
    this.chip,
    this.chip_tone = ChipTone.neutral,
    this.highlight = false,
    this.dim = false,
  });

  final CatalogNode node;
  final int number;
  final VoidCallback on_tap;
  final String? chip;
  final ChipTone chip_tone;
  final bool highlight;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final level = node.depth < Catalog.level_names.length
        ? Catalog.level_names[node.depth]
        : 'Item';
    return Opacity(
      opacity: dim ? 0.75 : 1,
      child: AppCard(
        on_tap: on_tap,
        color: highlight ? scheme.primaryContainer : null,
        border_color: highlight ? scheme.primary : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: LabelText(
                '$number',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Icon(node.icon, color: scheme.primary),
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
                  LabelText(
                    level,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (chip != null) ...[
              const SizedBox(width: 8),
              StatusChip(label: chip!, tone: chip_tone),
            ],
          ],
        ),
      ),
    );
  }
}
