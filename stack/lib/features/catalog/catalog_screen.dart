import 'package:flutter/material.dart';

import '../../core/navigation/catalog_navigator.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chip_row.dart';
import '../../core/widgets/details_table.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_pills.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import 'catalog_card.dart';
import 'catalog_stats.dart';
import 'old_money_catalog.dart';
import 'stack_bar.dart';
import 'stack_sheet.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final Map<String, CatalogFilter> _filters = {};

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final nav = state.catalog;
    final store = state.collected;
    return ListenableBuilder(
      listenable: Listenable.merge([nav, store]),
      builder: (context, _) {
        final node = nav.current;
        final is_root = node.id == Catalog.root_id;
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: nav.can_back
                ? IconButton(
                    tooltip: 'Prev',
                    onPressed: nav.back,
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                : null,
            title: MarqueeText(
              is_root ? 'Old Money' : node.title,
              style: Theme.of(context).appBarTheme.titleTextStyle ??
                  Theme.of(context).textTheme.titleLarge,
            ),
            actions: [
              if (!is_root)
                IconButton(
                  tooltip: 'Catalog Home',
                  onPressed: () => nav.go_to(Catalog.root_id),
                  icon: const Icon(Icons.home_outlined),
                ),
              IconButton(
                tooltip: 'Stack',
                onPressed: () => show_stack_sheet(context, nav),
                icon: Badge(
                  isLabelVisible: nav.depth > 1,
                  backgroundColor: scheme.primary,
                  label: Text('${nav.depth}'),
                  child: const Icon(Icons.layers_outlined),
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, animation) =>
                      FadeTransition(opacity: animation, child: child),
                  child: _NodePage(
                    key: ValueKey(node.id),
                    node: node,
                    nav: nav,
                    ids: store.ids,
                    ready: store.ready,
                    filter: _filters[node.id] ?? CatalogFilter.all,
                    on_filter: (filter) =>
                        setState(() => _filters[node.id] = filter),
                    on_toggle: store.toggle,
                  ),
                ),
              ),
              StackBar(
                nav: nav,
                on_stack: () => show_stack_sheet(context, nav),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NodePage extends StatelessWidget {
  const _NodePage({
    super.key,
    required this.node,
    required this.nav,
    required this.ids,
    required this.ready,
    required this.filter,
    required this.on_filter,
    required this.on_toggle,
  });

  final CatalogNode node;
  final CatalogNavigator nav;
  final Set<String> ids;
  final bool ready;
  final CatalogFilter filter;
  final ValueChanged<CatalogFilter> on_filter;
  final ValueChanged<String> on_toggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final is_root = node.id == Catalog.root_id;
    final facts = catalog_facts(node, ids);
    return ListView(
      key: PageStorageKey<String>('catalog_${node.id}'),
      padding: const EdgeInsets.fromLTRB(
        AppTheme.page_padding,
        4,
        AppTheme.page_padding,
        24,
      ),
      children: [
        if (!is_root) ...[
          _Crumbs(node: node, nav: nav),
          const SizedBox(height: 12),
        ],
        _Header(node: node, facts: facts, ready: ready),
        const SizedBox(height: 18),
        if (is_root) ..._root_extras(context),
        if (node.is_leaf)
          ..._leaf_body(context, scheme)
        else
          ..._branch_body(context),
      ],
    );
  }

  List<Widget> _root_extras(BuildContext context) {
    final targets = next_to_find(ids);
    if (targets.isEmpty) return const [];
    return [
      const SectionHeader(title: 'Next To Find'),
      const SizedBox(height: 8),
      for (final target in targets) ...[
        CatalogCard(
          node: target,
          ids: ids,
          on_open: () => nav.open(target.id),
          on_toggle: () => on_toggle(target.id),
        ),
        const SizedBox(height: 10),
      ],
      const SizedBox(height: 8),
    ];
  }

  List<Widget> _branch_body(BuildContext context) {
    final shown = [
      for (final child in node.children)
        if (filter.keeps(child, ids)) child,
    ];
    final kind = child_kind(node);
    return [
      SectionHeader(title: kind),
      const SizedBox(height: 10),
      FilterPills(
        labels: [for (final entry in CatalogFilter.values) entry.label],
        selected: filter.index,
        on_selected: (index) => on_filter(CatalogFilter.values[index]),
      ),
      const SizedBox(height: 8),
      LabelText(
        'Showing ${shown.length} of ${node.children.length}',
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 10),
      if (shown.isEmpty)
        EmptyState(
          icon: Icons.filter_alt_off_outlined,
          title: 'Nothing Here',
          message: 'No ${kind.toLowerCase()} match this filter.',
          action_label: 'Show All',
          on_action: () => on_filter(CatalogFilter.all),
        )
      else
        for (final child in shown) ...[
          CatalogCard(
            node: child,
            ids: ids,
            on_open: () => nav.open(child.id),
            on_toggle: child.is_leaf ? () => on_toggle(child.id) : null,
          ),
          const SizedBox(height: 10),
        ],
    ];
  }

  List<Widget> _leaf_body(BuildContext context, ColorScheme scheme) {
    final done = ids.contains(node.id);
    final parent = Catalog.by_id(node.parent_id);
    final siblings = parent == null
        ? const <CatalogNode>[]
        : parent.children.where((entry) => entry.id != node.id).take(4).toList();
    return [
      const SectionHeader(title: 'Details'),
      const SizedBox(height: 8),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DetailsTable(
              rows: [
                MapEntry('Level', _level_name(node)),
                if (node.years.isNotEmpty) MapEntry('Years', node.years),
                if (node.material.isNotEmpty)
                  MapEntry('Material', node.material),
                MapEntry('Rarity', node.rarity.label),
                if (node.status.isNotEmpty) MapEntry('Status', node.status),
                MapEntry('Collected', done ? 'Yes' : 'Not Yet'),
              ],
            ),
            if (node.note.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                node.note,
                style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: ready ? () => on_toggle(node.id) : null,
              icon: Icon(
                done
                    ? Icons.check_circle_rounded
                    : Icons.add_circle_outline_rounded,
              ),
              label: LabelText(done ? 'Collected' : 'Mark Collected'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
              ),
            ),
          ],
        ),
      ),
      if (siblings.isNotEmpty) ...[
        const SizedBox(height: 20),
        SectionHeader(title: 'Also In ${parent!.title}'),
        const SizedBox(height: 8),
        for (final sibling in siblings) ...[
          CatalogCard(
            node: sibling,
            ids: ids,
            on_open: () => nav.open(sibling.id),
            on_toggle: sibling.is_leaf ? () => on_toggle(sibling.id) : null,
          ),
          const SizedBox(height: 10),
        ],
      ],
    ];
  }

  String _level_name(CatalogNode target) => target.depth < Catalog.level_names.length
      ? Catalog.level_names[target.depth]
      : 'Item';
}

class _Crumbs extends StatelessWidget {
  const _Crumbs({required this.node, required this.nav});

  final CatalogNode node;
  final CatalogNavigator nav;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final chain = Catalog.path(node.id);
    return ChipRow(
      gap: 4,
      children: [
        for (var i = 0; i < chain.length; i++) ...[
          if (i > 0)
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: i == chain.length - 1 ? null : () => nav.go_to(chain[i].id),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: LabelText(
                i == 0 ? 'Catalog' : chain[i].title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: i == chain.length - 1
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: i == chain.length - 1
                      ? scheme.onSurface
                      : scheme.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.node, required this.facts, required this.ready});

  final CatalogNode node;
  final CatalogFacts facts;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final is_root = node.id == Catalog.root_id;
    final percent = (facts.progress * 100).round();
    final info = <MapEntry<String, String>>[
      if (facts.span.isNotEmpty) MapEntry('Years', facts.span),
      if (facts.materials.isNotEmpty)
        MapEntry('Material', facts.materials.take(3).join(', ')),
      if (!node.is_leaf)
        MapEntry(
          child_kind(node),
          '${node.children.length}',
        ),
    ];
    return AppCard(
      color: scheme.primaryContainer,
      border_color: scheme.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(node.icon, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: MarqueeText(
                  is_root ? 'Old Philippine Money' : node.title,
                  style: is_root ? text.titleLarge : text.titleMedium,
                ),
              ),
              if (!is_root) ...[
                const SizedBox(width: 8),
                StatusChip(
                  label: node.is_leaf ? node.rarity.label : facts.rarest.label,
                  tone: rarity_tone(node.is_leaf ? node.rarity : facts.rarest),
                ),
              ],
            ],
          ),
          if (node.blurb.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              node.blurb,
              maxLines: is_root ? 4 : 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatTile(value: '${facts.collected}', label: 'Collected'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(value: '${facts.total}', label: 'Pieces'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  value: '${facts.hard_left}',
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
              value: ready ? facts.progress : 0,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          LabelText(
            ready ? '$percent% collected' : 'Loading your collection',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          if (!node.is_leaf) ...[
            const SizedBox(height: 14),
            RarityBar(counts: facts.rarity),
            const SizedBox(height: 8),
            RarityLegend(counts: facts.rarity),
          ],
          if (info.isNotEmpty) ...[
            const SizedBox(height: 14),
            DetailsTable(rows: info),
          ],
        ],
      ),
    );
  }
}
