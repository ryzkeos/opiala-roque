import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chip_row.dart';
import '../../core/widgets/details_table.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import 'old_money_catalog.dart';

const String collected_key = 'old_money_collected';

Future<Set<String>> load_collected() async {
  final prefs = await SharedPreferences.getInstance();
  return (prefs.getStringList(collected_key) ?? const <String>[]).toSet();
}

Future<Set<String>> toggle_collected(Set<String> ids, String id) async {
  final next = Set<String>.of(ids);
  if (!next.remove(id)) next.add(id);
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(collected_key, next.toList()..sort());
  return next;
}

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

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  Set<String> _ids = const {};
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ids = await load_collected();
    if (!mounted) return;
    setState(() {
      _ids = ids;
      _ready = true;
    });
  }

  Future<void> _open(CatalogNode node) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CatalogLevelScreen(node: node)),
    );
    if (!mounted) return;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final total = Catalog.root.total;
    final collected = Catalog.root.collected_in(_ids);
    final hard = Catalog.root.hard_left(_ids);
    final percent = total == 0 ? 0.0 : collected / total;
    return Scaffold(
      appBar: AppBar(title: const Text('Old Money')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          28,
        ),
        children: [
          AppCard(
            color: scheme.primaryContainer,
            border_color: scheme.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  'Old Philippine Money',
                  style: text.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  Catalog.root.blurb,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: StatTile(value: '$collected', label: 'Collected'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatTile(value: '$total', label: 'In Catalog'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatTile(
                        value: '$hard',
                        label: 'Hard Left',
                        highlight: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _ready ? percent : 0,
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 8),
                LabelText(
                  _ready
                      ? '${(percent * 100).round()}% of the catalog collected'
                      : 'Loading your collection',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ChipRow(
            children: [
              for (final rarity in Rarity.values)
                StatusChip(label: rarity.label, tone: rarity_tone(rarity)),
            ],
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Eras'),
          const SizedBox(height: 8),
          for (final era in Catalog.root.children) ...[
            _NodeRow(node: era, ids: _ids, on_tap: () => _open(era)),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class CatalogLevelScreen extends StatefulWidget {
  const CatalogLevelScreen({super.key, required this.node});

  final CatalogNode node;

  @override
  State<CatalogLevelScreen> createState() => _CatalogLevelScreenState();
}

class _CatalogLevelScreenState extends State<CatalogLevelScreen> {
  Set<String> _ids = const {};
  bool _ready = false;

  CatalogNode get node => widget.node;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ids = await load_collected();
    if (!mounted) return;
    setState(() {
      _ids = ids;
      _ready = true;
    });
  }

  Future<void> _toggle() async {
    final next = await toggle_collected(_ids, node.id);
    if (!mounted) return;
    setState(() => _ids = next);
  }

  Future<void> _open(CatalogNode child) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CatalogLevelScreen(node: child)),
    );
    if (!mounted) return;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final total = node.total;
    final collected = node.collected_in(_ids);
    final hard = node.hard_left(_ids);
    final percent = total == 0 ? 0.0 : collected / total;
    final done = node.is_leaf && _ids.contains(node.id);
    final plural = node.depth < Catalog.level_plurals.length
        ? Catalog.level_plurals[node.depth]
        : 'Items';
    final crumbs = Catalog.path(node.id).map((entry) => entry.title).join(' / ');
    return Scaffold(
      appBar: AppBar(title: Text(node.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          28,
        ),
        children: [
          LabelText(
            crumbs,
            max_lines: 2,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 10),
          AppCard(
            color: node.is_leaf && done ? scheme.primaryContainer : null,
            border_color: node.is_leaf && done ? scheme.primary : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(node.icon, color: scheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MarqueeText(node.title, style: text.titleMedium),
                    ),
                    StatusChip(
                      label: node.rarity.label,
                      tone: rarity_tone(node.rarity),
                    ),
                  ],
                ),
                if (node.blurb.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    node.blurb,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: StatTile(value: '$collected', label: 'Collected'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatTile(value: '$total', label: 'Pieces'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatTile(
                        value: '$hard',
                        label: 'Hard Left',
                        highlight: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _ready ? percent : 0,
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (node.is_leaf) ...[
            const SectionHeader(title: 'Details'),
            const SizedBox(height: 8),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DetailsTable(
                    rows: [
                      if (node.years.isNotEmpty)
                        MapEntry('Years', node.years),
                      if (node.material.isNotEmpty)
                        MapEntry('Material', node.material),
                      MapEntry('Rarity', node.rarity.label),
                      if (node.status.isNotEmpty)
                        MapEntry('Status', node.status),
                    ],
                  ),
                  if (node.note.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      node.note,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _ready ? _toggle : null,
                    icon: Icon(
                      done
                          ? Icons.check_circle_rounded
                          : Icons.add_circle_outline_rounded,
                    ),
                    label: Text(done ? 'Collected' : 'Mark Collected'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            SectionHeader(title: plural),
            const SizedBox(height: 8),
            for (final child in node.children) ...[
              _NodeRow(node: child, ids: _ids, on_tap: () => _open(child)),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}

class _NodeRow extends StatelessWidget {
  const _NodeRow({
    required this.node,
    required this.ids,
    required this.on_tap,
  });

  final CatalogNode node;
  final Set<String> ids;
  final VoidCallback on_tap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final collected = node.collected_in(ids);
    final total = node.total;
    final done = node.is_leaf && ids.contains(node.id);
    return AppCard(
      on_tap: on_tap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: done ? scheme.primary : scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              done ? Icons.check_rounded : node.icon,
              color: done ? scheme.onPrimary : scheme.primary,
              size: 22,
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
                  node.is_leaf
                      ? (node.years.isEmpty ? node.rarity.label : node.years)
                      : '$collected of $total collected',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (node.is_leaf)
            StatusChip(
              label: done ? 'Collected' : node.rarity.label,
              tone: done ? ChipTone.success : rarity_tone(node.rarity),
            )
          else
            LabelText(
              '$collected/$total',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: collected == total ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
