import 'old_money_catalog.dart';

class RarityCounts {
  const RarityCounts({
    required this.common,
    required this.scarce,
    required this.rare,
    required this.very_rare,
  });

  final int common;
  final int scarce;
  final int rare;
  final int very_rare;

  int get total => common + scarce + rare + very_rare;

  int of(Rarity rarity) {
    switch (rarity) {
      case Rarity.common:
        return common;
      case Rarity.scarce:
        return scarce;
      case Rarity.rare:
        return rare;
      case Rarity.very_rare:
        return very_rare;
    }
  }
}

class CatalogFacts {
  const CatalogFacts({
    required this.total,
    required this.collected,
    required this.hard_left,
    required this.rarity,
    required this.first_year,
    required this.last_year,
    required this.materials,
    required this.rarest,
  });

  final int total;
  final int collected;
  final int hard_left;
  final RarityCounts rarity;
  final int? first_year;
  final int? last_year;
  final List<String> materials;
  final Rarity rarest;

  int get missing => total - collected;

  double get progress => total == 0 ? 0 : collected / total;

  bool get complete => total > 0 && collected == total;

  String get span {
    final first = first_year;
    final last = last_year;
    if (first == null || last == null) return '';
    return first == last ? '$first' : '$first-$last';
  }
}

final RegExp _year_pattern = RegExp(r'\d{4}');

CatalogFacts catalog_facts(CatalogNode node, Set<String> ids) {
  var common = 0;
  var scarce = 0;
  var rare = 0;
  var very_rare = 0;
  var collected = 0;
  var hard_left = 0;
  int? first_year;
  int? last_year;
  final materials = <String>[];
  var rarest = Rarity.common;
  for (final leaf in node.leaves) {
    switch (leaf.rarity) {
      case Rarity.common:
        common++;
        break;
      case Rarity.scarce:
        scarce++;
        break;
      case Rarity.rare:
        rare++;
        break;
      case Rarity.very_rare:
        very_rare++;
        break;
    }
    if (leaf.rarity.index > rarest.index) rarest = leaf.rarity;
    final owned = ids.contains(leaf.id);
    if (owned) collected++;
    if (leaf.rarity.is_hard && !owned) hard_left++;
    for (final match in _year_pattern.allMatches(leaf.years)) {
      final year = int.parse(match.group(0)!);
      if (first_year == null || year < first_year) first_year = year;
      if (last_year == null || year > last_year) last_year = year;
    }
    final material = leaf.material.trim();
    if (material.isNotEmpty && !materials.contains(material)) {
      materials.add(material);
    }
  }
  return CatalogFacts(
    total: common + scarce + rare + very_rare,
    collected: collected,
    hard_left: hard_left,
    rarity: RarityCounts(
      common: common,
      scarce: scarce,
      rare: rare,
      very_rare: very_rare,
    ),
    first_year: first_year,
    last_year: last_year,
    materials: materials,
    rarest: rarest,
  );
}

enum CatalogFilter { all, missing, collected, hard }

extension CatalogFilterText on CatalogFilter {
  String get label {
    switch (this) {
      case CatalogFilter.all:
        return 'All';
      case CatalogFilter.missing:
        return 'Missing';
      case CatalogFilter.collected:
        return 'Collected';
      case CatalogFilter.hard:
        return 'Hard Left';
    }
  }

  bool keeps(CatalogNode node, Set<String> ids) {
    switch (this) {
      case CatalogFilter.all:
        return true;
      case CatalogFilter.missing:
        return node.collected_in(ids) < node.total;
      case CatalogFilter.collected:
        return node.collected_in(ids) > 0;
      case CatalogFilter.hard:
        return node.hard_left(ids) > 0;
    }
  }
}

String plural_of(int count, String one, String many) =>
    count == 1 ? '1 $one' : '$count $many';

String child_kind(CatalogNode node) {
  final next_depth = node.depth + 1;
  return next_depth < Catalog.level_plurals.length
      ? Catalog.level_plurals[next_depth]
      : 'Items';
}

String child_kind_one(CatalogNode node) {
  final next_depth = node.depth + 1;
  return next_depth < Catalog.level_names.length
      ? Catalog.level_names[next_depth]
      : 'Item';
}

List<CatalogNode> next_to_find(Set<String> ids, {int limit = 3}) {
  final hard = Catalog.root.leaves
      .where((leaf) => leaf.rarity.is_hard && !ids.contains(leaf.id))
      .toList()
    ..sort((a, b) {
      final by_rarity = b.rarity.index.compareTo(a.rarity.index);
      return by_rarity != 0 ? by_rarity : a.title.compareTo(b.title);
    });
  return hard.take(limit).toList();
}

String trail_text(CatalogNode node) =>
    Catalog.path(node.id).skip(1).map((entry) => entry.title).join(' / ');
