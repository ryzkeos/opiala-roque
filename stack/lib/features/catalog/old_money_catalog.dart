import 'package:flutter/material.dart';

enum Rarity { common, scarce, rare, very_rare }

extension RarityText on Rarity {
  String get label {
    switch (this) {
      case Rarity.common:
        return 'Common';
      case Rarity.scarce:
        return 'Scarce';
      case Rarity.rare:
        return 'Rare';
      case Rarity.very_rare:
        return 'Very Rare';
    }
  }

  bool get is_hard => this == Rarity.rare || this == Rarity.very_rare;
}

class CatalogNode {
  CatalogNode(
    this.title, {
    this.blurb = '',
    this.icon = Icons.folder_outlined,
    this.children = const [],
    this.years = '',
    this.material = '',
    this.rarity = Rarity.common,
    this.status = '',
    this.note = '',
  });

  final String title;
  final String blurb;
  final IconData icon;
  final List<CatalogNode> children;
  final String years;
  final String material;
  final Rarity rarity;
  final String status;
  final String note;

  String id = '';
  String parent_id = '';
  int depth = 0;

  bool get is_leaf => children.isEmpty;

  int get total {
    if (is_leaf) return 1;
    var sum = 0;
    for (final child in children) {
      sum += child.total;
    }
    return sum;
  }

  int collected_in(Set<String> ids) {
    if (is_leaf) return ids.contains(id) ? 1 : 0;
    var sum = 0;
    for (final child in children) {
      sum += child.collected_in(ids);
    }
    return sum;
  }

  int hard_left(Set<String> ids) {
    if (is_leaf) return rarity.is_hard && !ids.contains(id) ? 1 : 0;
    var sum = 0;
    for (final child in children) {
      sum += child.hard_left(ids);
    }
    return sum;
  }

  Iterable<CatalogNode> get leaves sync* {
    if (is_leaf) {
      yield this;
      return;
    }
    for (final child in children) {
      yield* child.leaves;
    }
  }
}

class Catalog {
  Catalog._();

  static const String root_id = 'root';
  static const int max_depth = 5;

  static const List<String> level_names = [
    'Catalog',
    'Era',
    'Series',
    'Class',
    'Denomination',
    'Variant',
  ];

  static const List<String> level_plurals = [
    'Catalog',
    'Eras',
    'Series',
    'Classes',
    'Denominations',
    'Variants',
  ];

  static final Map<String, CatalogNode> _index = {};
  static final CatalogNode root = _build();

  static CatalogNode _build() {
    final node = CatalogNode(
      'Old Philippine Money',
      blurb:
          'Old coins and notes to collect in the Philippines. Open an era, then a series, a class, a denomination and a variant.',
      icon: Icons.account_balance_outlined,
      children: _eras(),
    );
    node.id = root_id;
    node.depth = 0;
    _index[root_id] = node;
    _assign(node);
    return node;
  }

  static CatalogNode? by_id(String id) => _index[id];

  static List<CatalogNode> path(String id) {
    final chain = <CatalogNode>[];
    var node = _index[id];
    while (node != null) {
      chain.insert(0, node);
      if (node.parent_id.isEmpty) break;
      node = _index[node.parent_id];
    }
    return chain;
  }

  static String _slug(String title) => title
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');

  static void _assign(CatalogNode node) {
    for (final child in node.children) {
      child.parent_id = node.id;
      child.depth = node.depth + 1;
      child.id = '${node.id}.${_slug(child.title)}';
      _index[child.id] = child;
      _assign(child);
    }
  }
}

CatalogNode _era(
  String title,
  String blurb,
  IconData icon,
  List<CatalogNode> children,
) =>
    CatalogNode(title, blurb: blurb, icon: icon, children: children);

CatalogNode _series(
  String title,
  String blurb,
  List<CatalogNode> children,
) =>
    CatalogNode(
      title,
      blurb: blurb,
      icon: Icons.layers_outlined,
      children: children,
    );

CatalogNode _klass(
  String title,
  String blurb,
  List<CatalogNode> children,
) =>
    CatalogNode(
      title,
      blurb: blurb,
      icon: Icons.category_outlined,
      children: children,
    );

CatalogNode _denom(
  String title, {
  String years = '',
  String material = '',
  Rarity rarity = Rarity.common,
  String status = '',
  String note = '',
  List<CatalogNode> children = const [],
}) =>
    CatalogNode(
      title,
      years: years,
      material: material,
      rarity: rarity,
      status: status,
      note: note,
      icon: Icons.payments_outlined,
      children: children,
    );

CatalogNode _variant(
  String title, {
  String years = '',
  String material = '',
  Rarity rarity = Rarity.common,
  String status = '',
  String note = '',
}) =>
    CatalogNode(
      title,
      years: years,
      material: material,
      rarity: rarity,
      status: status,
      note: note,
      icon: Icons.toll_outlined,
    );

List<CatalogNode> _eras() => [
      _era(
        'Spanish Colonial',
        'Coins and notes from 1565 to 1898, from the Manila galleon trade to the Malolos republic.',
        Icons.history_edu_rounded,
        [
          _series(
            'Spanish-Philippine Coinage',
            'Struck for the islands under the Spanish crown, from Isabel II silver to Alfonso XII gold.',
            [
              _klass('Gold Coins', 'The highest denominations struck for the colony.', [
                _denom(
                  '4 Escudos',
                  years: '1861-1868',
                  material: 'Gold 875',
                  rarity: Rarity.very_rare,
                  status: 'Demonetized',
                  note: 'The largest gold piece of the Isabel II series.',
                  children: [
                    _variant(
                      'Isabel II',
                      years: '1861-1868',
                      material: 'Gold 875',
                      rarity: Rarity.very_rare,
                      status: 'Demonetized',
                      note: 'Young bust of Isabel II on the obverse.',
                    ),
                  ],
                ),
                _denom(
                  '2 Escudos',
                  years: '1877-1885',
                  material: 'Gold 875',
                  rarity: Rarity.very_rare,
                  status: 'Demonetized',
                  note: 'Alfonso XII gold, struck late in the Spanish period.',
                  children: [
                    _variant(
                      'Alfonso XII',
                      years: '1877-1885',
                      material: 'Gold 875',
                      rarity: Rarity.very_rare,
                      status: 'Demonetized',
                      note: 'The last gold coins issued before 1898.',
                    ),
                  ],
                ),
                _denom(
                  '1 Escudo',
                  years: '1861-1868',
                  material: 'Gold 875',
                  rarity: Rarity.rare,
                  status: 'Demonetized',
                  note: 'Small gold coin of the Isabel II era.',
                ),
              ]),
              _klass('Silver Coins', 'The peso fuerte and its fractions.', [
                _denom(
                  '1 Peso Fuerte',
                  years: '1861-1885',
                  material: 'Silver 900',
                  rarity: Rarity.rare,
                  status: 'Demonetized',
                  note: 'The anchor silver coin of the Spanish Philippines.',
                  children: [
                    _variant(
                      'Isabel II',
                      years: '1861-1868',
                      material: 'Silver 900',
                      rarity: Rarity.rare,
                      status: 'Demonetized',
                      note: 'First peso fuerte with the Isabel II portrait.',
                    ),
                    _variant(
                      'Alfonso XII',
                      years: '1877-1885',
                      material: 'Silver 900',
                      rarity: Rarity.rare,
                      status: 'Demonetized',
                      note: 'Later portrait type, still common in trade hoards.',
                    ),
                  ],
                ),
                _denom(
                  '50 Centimos',
                  years: '1861-1885',
                  material: 'Silver 835',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Half peso, heavily circulated in the colony.',
                ),
                _denom(
                  '20 Centimos',
                  years: '1861-1885',
                  material: 'Silver 835',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Small silver for daily market trade.',
                ),
                _denom(
                  '10 Centimos',
                  years: '1861-1885',
                  material: 'Silver 835',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'The smallest silver fraction of the series.',
                ),
              ]),
              _klass('Copper Coins', 'Maravedi pieces for small change.', [
                _denom(
                  '8 Maravedis',
                  years: '1861-1864',
                  material: 'Copper',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'The big copper coin of the early Isabel II issues.',
                  children: [
                    _variant(
                      '1861 Issue',
                      years: '1861',
                      material: 'Copper',
                      rarity: Rarity.scarce,
                      status: 'Demonetized',
                      note: 'First year of the decimal maravedi reform.',
                    ),
                    _variant(
                      '1864 Issue',
                      years: '1864',
                      material: 'Copper',
                      rarity: Rarity.rare,
                      status: 'Demonetized',
                      note: 'Short mintage, hard to find in high grade.',
                    ),
                  ],
                ),
                _denom(
                  '4 Maravedis',
                  years: '1861-1868',
                  material: 'Copper',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Mid copper value for the public market.',
                ),
                _denom(
                  '2 Maravedis',
                  years: '1861-1868',
                  material: 'Copper',
                  rarity: Rarity.common,
                  status: 'Demonetized',
                  note: 'Everyday copper piece, often dug in old towns.',
                ),
                _denom(
                  '1 Maravedi',
                  years: '1861-1868',
                  material: 'Copper',
                  rarity: Rarity.common,
                  status: 'Demonetized',
                  note: 'Smallest Spanish copper coin used in the islands.',
                ),
              ]),
            ],
          ),
          _series(
            'Revolutionary Issues',
            'Money of the First Philippine Republic, struck and printed at Malolos in 1898 and 1899.',
            [
              _klass('Silver Coins', 'Coins of the Malolos republic.', [
                _denom(
                  '1 Peso',
                  years: '1898-1899',
                  material: 'Silver',
                  rarity: Rarity.very_rare,
                  status: 'Obsolete',
                  note: 'The peso of the First Republic, few survive.',
                  children: [
                    _variant(
                      'Malolos Issue',
                      years: '1898-1899',
                      material: 'Silver',
                      rarity: Rarity.very_rare,
                      status: 'Obsolete',
                      note: 'Struck under Emilio Aguinaldo at the Malolos mint.',
                    ),
                  ],
                ),
                _denom(
                  '50 Centimos',
                  years: '1898-1899',
                  material: 'Silver',
                  rarity: Rarity.rare,
                  status: 'Obsolete',
                  note: 'Half peso of the revolutionary government.',
                ),
                _denom(
                  '20 Centimos',
                  years: '1898-1899',
                  material: 'Silver',
                  rarity: Rarity.rare,
                  status: 'Obsolete',
                  note: 'Small silver of the republic.',
                ),
                _denom(
                  '10 Centimos',
                  years: '1898-1899',
                  material: 'Silver',
                  rarity: Rarity.scarce,
                  status: 'Obsolete',
                  note: 'The most often seen revolutionary silver.',
                ),
              ]),
              _klass('Paper Money', 'Malolos treasury notes.', [
                _denom(
                  '5 Pesos',
                  years: '1898-1899',
                  material: 'Paper',
                  rarity: Rarity.very_rare,
                  status: 'Obsolete',
                  note: 'Large Malolos note, a centerpiece of any collection.',
                  children: [
                    _variant(
                      'Malolos Issue',
                      years: '1898-1899',
                      material: 'Paper',
                      rarity: Rarity.very_rare,
                      status: 'Obsolete',
                      note: 'Hand signed by republic officials.',
                    ),
                  ],
                ),
                _denom(
                  '2 Pesos',
                  years: '1898-1899',
                  material: 'Paper',
                  rarity: Rarity.very_rare,
                  status: 'Obsolete',
                  note: 'Rare middle value of the Malolos paper series.',
                  children: [
                    _variant(
                      'Malolos Issue',
                      years: '1898-1899',
                      material: 'Paper',
                      rarity: Rarity.very_rare,
                      status: 'Obsolete',
                      note: 'Few examples escaped the American occupation.',
                    ),
                  ],
                ),
                _denom(
                  '1 Peso',
                  years: '1898-1899',
                  material: 'Paper',
                  rarity: Rarity.rare,
                  status: 'Obsolete',
                  note: 'The entry note of the revolutionary paper money.',
                  children: [
                    _variant(
                      'Malolos Issue',
                      years: '1898-1899',
                      material: 'Paper',
                      rarity: Rarity.rare,
                      status: 'Obsolete',
                      note: 'Printed on thin local paper.',
                    ),
                  ],
                ),
              ]),
            ],
          ),
        ],
      ),
      _era(
        'American Colonial',
        'Money from 1903 to 1945, from the US-Philippines silver series to the Japanese occupation notes.',
        Icons.flag_outlined,
        [
          _series(
            'US-Philippines Coinage',
            'Coins struck by the United States for the islands until the war.',
            [
              _klass('Silver Coins', 'The peso and its silver fractions.', [
                _denom(
                  '1 Peso',
                  years: '1903-1945',
                  material: 'Silver 800',
                  rarity: Rarity.rare,
                  status: 'Demonetized',
                  note: 'The workhorse silver peso of the American period.',
                  children: [
                    _variant(
                      '1903 First Strike',
                      years: '1903',
                      material: 'Silver 900',
                      rarity: Rarity.rare,
                      status: 'Demonetized',
                      note: 'First year, with the full American shield reverse.',
                    ),
                    _variant(
                      '1907-S',
                      years: '1907',
                      material: 'Silver 800',
                      rarity: Rarity.very_rare,
                      status: 'Demonetized',
                      note: 'San Francisco mint key date for the series.',
                    ),
                  ],
                ),
                _denom(
                  '50 Centavos',
                  years: '1903-1945',
                  material: 'Silver 750',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Half peso, widely used in inter-island trade.',
                  children: [
                    _variant(
                      '1945 Liberation',
                      years: '1945',
                      material: 'Silver 750',
                      rarity: Rarity.scarce,
                      status: 'Demonetized',
                      note: 'Struck after the return of American forces.',
                    ),
                  ],
                ),
                _denom(
                  '20 Centavos',
                  years: '1903-1945',
                  material: 'Silver 750',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Small silver for the daily market.',
                ),
                _denom(
                  '10 Centavos',
                  years: '1903-1945',
                  material: 'Silver 750',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Smallest silver coin of the series.',
                ),
              ]),
              _klass('Nickel Coins', 'Five centavo pieces.', [
                _denom(
                  '5 Centavos',
                  years: '1903-1945',
                  material: 'Nickel',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Nickel five, the bridge between silver and bronze.',
                ),
              ]),
              _klass('Bronze Coins', 'Centavo pieces for the public market.', [
                _denom(
                  '1 Centavo',
                  years: '1903-1944',
                  material: 'Bronze',
                  rarity: Rarity.common,
                  status: 'Demonetized',
                  note: 'The most common American period coin in the Philippines.',
                  children: [
                    _variant(
                      '1903 Issue',
                      years: '1903',
                      material: 'Bronze',
                      rarity: Rarity.common,
                      status: 'Demonetized',
                      note: 'First year of the series, with the Filipino man portrait.',
                    ),
                    _variant(
                      '1944 Issue',
                      years: '1944',
                      material: 'Bronze',
                      rarity: Rarity.scarce,
                      status: 'Demonetized',
                      note: 'Late war strike, often found corroded.',
                    ),
                  ],
                ),
                _denom(
                  '1/2 Centavo',
                  years: '1903-1908',
                  material: 'Bronze',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Half centavo, the smallest coin ever issued for the islands.',
                ),
              ]),
            ],
          ),
          _series(
            'US-Philippines Treasury',
            'Paper money issued by the insular government.',
            [
              _klass('Silver Certificates', 'Notes backed by silver dollars.', [
                _denom(
                  '1 Peso',
                  years: '1903-1918',
                  material: 'Paper',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'The first US-Philippines treasury note.',
                  children: [
                    _variant(
                      '1903 Issue',
                      years: '1903',
                      material: 'Paper',
                      rarity: Rarity.scarce,
                      status: 'Demonetized',
                      note: 'Large size note with the seal of the insular government.',
                    ),
                  ],
                ),
                _denom(
                  '2 Pesos',
                  years: '1903-1918',
                  material: 'Paper',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Two peso silver certificate.',
                ),
                _denom(
                  '5 Pesos',
                  years: '1903-1918',
                  material: 'Paper',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Five peso note, common in wartime hoards.',
                ),
                _denom(
                  '10 Pesos',
                  years: '1903-1918',
                  material: 'Paper',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Ten peso silver certificate.',
                ),
                _denom(
                  '20 Pesos',
                  years: '1903-1918',
                  material: 'Paper',
                  rarity: Rarity.rare,
                  status: 'Demonetized',
                  note: 'The largest regular silver certificate.',
                ),
              ]),
              _klass('Victory Notes', 'Notes issued for the liberation.', [
                _denom('1 Peso', years: '1944', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Victory note of the liberation year.'),
                _denom('2 Pesos', years: '1944', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Victory two peso note.'),
                _denom('5 Pesos', years: '1944', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Victory five peso note.'),
                _denom('10 Pesos', years: '1944', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Victory ten peso note.'),
                _denom('20 Pesos', years: '1944', material: 'Paper', rarity: Rarity.rare, status: 'Demonetized', note: 'Victory twenty peso note.'),
                _denom(
                  '100 Pesos',
                  years: '1944',
                  material: 'Paper',
                  rarity: Rarity.rare,
                  status: 'Demonetized',
                  note: 'The highest victory note, printed in small numbers.',
                  children: [
                    _variant(
                      'Victory Series No. 66',
                      years: '1944',
                      material: 'Paper',
                      rarity: Rarity.rare,
                      status: 'Demonetized',
                      note: 'The famous no. 66 series, a collector favorite.',
                    ),
                  ],
                ),
              ]),
            ],
          ),
          _series(
            'Japanese Occupation',
            'Notes and coins forced into use from 1942 to 1945.',
            [
              _klass('Military Notes', 'Occupation peso notes, the wartime inflation money.', [
                _denom('1 Peso', years: '1942-1945', material: 'Paper', rarity: Rarity.common, status: 'Demonetized', note: 'The most common occupation note.'),
                _denom('5 Pesos', years: '1942-1945', material: 'Paper', rarity: Rarity.common, status: 'Demonetized', note: 'Five peso military note.'),
                _denom('10 Pesos', years: '1942-1945', material: 'Paper', rarity: Rarity.common, status: 'Demonetized', note: 'Ten peso military note.'),
                _denom('50 Pesos', years: '1942-1945', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Mid value occupation note.'),
                _denom('100 Pesos', years: '1942-1945', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Hundred peso military note.'),
                _denom('500 Pesos', years: '1942-1945', material: 'Paper', rarity: Rarity.rare, status: 'Demonetized', note: 'Large occupation note, scarce in clean grade.'),
                _denom(
                  '1000 Pesos',
                  years: '1942-1945',
                  material: 'Paper',
                  rarity: Rarity.rare,
                  status: 'Demonetized',
                  note: 'The top military note, printed in two issues.',
                  children: [
                    _variant('First Issue', years: '1942', material: 'Paper', rarity: Rarity.rare, status: 'Demonetized', note: 'First printing with the serial block.'),
                    _variant('Second Issue', years: '1944', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Later printing, more often seen.'),
                  ],
                ),
              ]),
              _klass('Emergency Notes', 'Provincial notes printed when supply ran out.', [
                _denom('1 Peso', years: '1942-1945', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Provincial emergency peso.'),
                _denom('2 Pesos', years: '1942-1945', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Provincial emergency two peso.'),
                _denom('5 Pesos', years: '1942-1945', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Provincial emergency five peso.'),
                _denom(
                  '10 Pesos',
                  years: '1942-1945',
                  material: 'Paper',
                  rarity: Rarity.rare,
                  status: 'Demonetized',
                  note: 'The hardest emergency note to complete by province.',
                  children: [
                    _variant('Provincial Issue', years: '1943', material: 'Paper', rarity: Rarity.rare, status: 'Demonetized', note: 'Local overprint of a provincial treasury.'),
                  ],
                ),
              ]),
              _klass('Occupation Coins', 'Coins struck under Japanese rule.', [
                _denom('1 Centavo', years: '1942-1944', material: 'Bronze', rarity: Rarity.common, status: 'Demonetized', note: 'Occupation centavo.'),
                _denom('5 Centavos', years: '1942-1944', material: 'Bronze', rarity: Rarity.common, status: 'Demonetized', note: 'Occupation five centavo.'),
                _denom('10 Centavos', years: '1942-1944', material: 'Bronze', rarity: Rarity.common, status: 'Demonetized', note: 'Occupation ten centavo.'),
                _denom('50 Centavos', years: '1942-1944', material: 'Bronze', rarity: Rarity.scarce, status: 'Demonetized', note: 'The largest occupation coin.'),
              ]),
            ],
          ),
        ],
      ),
      _era(
        'Postwar Republic',
        'Money from 1946 to 1994, from the English Series to the New Design Series.',
        Icons.account_balance_outlined,
        [
          _series(
            'English Series',
            'The first notes and coins of the independent republic, 1951 to 1970.',
            [
              _klass('Banknotes', 'English language notes with the old seal.', [
                _denom(
                  '1 Peso',
                  years: '1951-1970',
                  material: 'Paper',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'The first English Series note.',
                  children: [
                    _variant('1951 Issue', years: '1951', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Central Bank seal, English text.'),
                  ],
                ),
                _denom('2 Pesos', years: '1951-1970', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Two peso English Series note.'),
                _denom('5 Pesos', years: '1951-1970', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Five peso English Series note.'),
                _denom('10 Pesos', years: '1951-1970', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Ten peso English Series note.'),
                _denom('20 Pesos', years: '1951-1970', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Twenty peso English Series note.'),
                _denom('50 Pesos', years: '1951-1970', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Fifty peso English Series note.'),
                _denom('100 Pesos', years: '1951-1970', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Hundred peso English Series note.'),
                _denom(
                  '200 Pesos',
                  years: '1951-1970',
                  material: 'Paper',
                  rarity: Rarity.rare,
                  status: 'Demonetized',
                  note: 'The high value of the series, rarely seen.',
                  children: [
                    _variant('1951 Issue', years: '1951', material: 'Paper', rarity: Rarity.rare, status: 'Demonetized', note: 'Large format two hundred peso note.'),
                  ],
                ),
                _denom('500 Pesos', years: '1951-1970', material: 'Paper', rarity: Rarity.very_rare, status: 'Demonetized', note: 'The rarest regular English Series note.'),
              ]),
              _klass('Coins', 'Centavo coins of the English Series.', [
                _denom('1 Centavo', years: '1958-1970', material: 'Bronze', rarity: Rarity.common, status: 'Demonetized', note: 'Small bronze centavo.'),
                _denom('5 Centavos', years: '1958-1970', material: 'Brass', rarity: Rarity.common, status: 'Demonetized', note: 'Brass five centavo.'),
                _denom('10 Centavos', years: '1958-1970', material: 'Nickel-brass', rarity: Rarity.common, status: 'Demonetized', note: 'Ten centavo of the series.'),
                _denom('25 Centavos', years: '1958-1970', material: 'Nickel-brass', rarity: Rarity.common, status: 'Demonetized', note: 'Quarter centavo of the series.'),
                _denom(
                  '50 Centavos',
                  years: '1958-1970',
                  material: 'Nickel-brass',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'The largest English Series coin.',
                  children: [
                    _variant('1958 Issue', years: '1958', material: 'Nickel-brass', rarity: Rarity.scarce, status: 'Demonetized', note: 'First year of the coin series.'),
                  ],
                ),
              ]),
            ],
          ),
          _series(
            'Pilipino Series',
            'Notes and coins that switched the text to Pilipino, 1969 to 1974.',
            [
              _klass('Banknotes', 'Pilipino language notes.', [
                _denom(
                  '1 Piso',
                  years: '1969-1974',
                  material: 'Paper',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'The first Pilipino Series note.',
                  children: [
                    _variant('1969 Issue', years: '1969', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Portrait of Jose Rizal.'),
                  ],
                ),
                _denom('2 Piso', years: '1969-1974', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Two peso Pilipino note.'),
                _denom('5 Piso', years: '1969-1974', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Five peso Pilipino note.'),
                _denom('10 Piso', years: '1969-1974', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Ten peso Pilipino note.'),
                _denom('20 Piso', years: '1969-1974', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Twenty peso Pilipino note.'),
                _denom('50 Piso', years: '1969-1974', material: 'Paper', rarity: Rarity.rare, status: 'Demonetized', note: 'Fifty peso Pilipino note.'),
                _denom('100 Piso', years: '1969-1974', material: 'Paper', rarity: Rarity.rare, status: 'Demonetized', note: 'Hundred peso Pilipino note.'),
              ]),
              _klass('Coins', 'Sentimo coins of the Pilipino Series.', [
                _denom('1 Sentimo', years: '1969-1974', material: 'Aluminum', rarity: Rarity.common, status: 'Demonetized', note: 'Aluminum one sentimo.'),
                _denom('5 Sentimo', years: '1969-1974', material: 'Aluminum', rarity: Rarity.common, status: 'Demonetized', note: 'Aluminum five sentimo.'),
                _denom('10 Sentimo', years: '1969-1974', material: 'Nickel-brass', rarity: Rarity.common, status: 'Demonetized', note: 'Ten sentimo of the series.'),
                _denom('25 Sentimo', years: '1969-1974', material: 'Nickel-brass', rarity: Rarity.common, status: 'Demonetized', note: 'Twenty five sentimo.'),
                _denom('50 Sentimo', years: '1969-1974', material: 'Nickel-brass', rarity: Rarity.scarce, status: 'Demonetized', note: 'The largest Pilipino Series coin.'),
              ]),
            ],
          ),
          _series(
            'Ang Bagong Lipunan',
            'The New Society series, 1975 to 1985, with the bagong lipunan seal.',
            [
              _klass('Banknotes', 'Notes of the new society.', [
                _denom(
                  '2 Piso',
                  years: '1975-1985',
                  material: 'Paper',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Two peso note, later overprinted for the FAO.',
                  children: [
                    _variant('1975 Issue', years: '1975', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'First year with the new society seal.'),
                    _variant('1978 FAO Issue', years: '1978', material: 'Paper', rarity: Rarity.rare, status: 'Demonetized', note: 'Overprinted for the food and agriculture campaign.'),
                  ],
                ),
                _denom('5 Piso', years: '1975-1985', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Five peso new society note.'),
                _denom('10 Piso', years: '1975-1985', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Ten peso new society note.'),
                _denom('20 Piso', years: '1975-1985', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Twenty peso new society note.'),
                _denom('50 Piso', years: '1975-1985', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Fifty peso new society note.'),
                _denom(
                  '100 Piso',
                  years: '1975-1985',
                  material: 'Paper',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Hundred peso new society note.',
                  children: [
                    _variant('1975 Issue', years: '1975', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'First year of the series.'),
                  ],
                ),
              ]),
              _klass('Coins', 'Sentimo and piso coins of the new society.', [
                _denom('1 Sentimo', years: '1975-1985', material: 'Aluminum', rarity: Rarity.common, status: 'Demonetized', note: 'Small aluminum sentimo.'),
                _denom('5 Sentimo', years: '1975-1985', material: 'Aluminum', rarity: Rarity.common, status: 'Demonetized', note: 'Aluminum five sentimo.'),
                _denom('10 Sentimo', years: '1975-1985', material: 'Aluminum', rarity: Rarity.common, status: 'Demonetized', note: 'Aluminum ten sentimo.'),
                _denom('25 Sentimo', years: '1975-1985', material: 'Nickel-brass', rarity: Rarity.common, status: 'Demonetized', note: 'Twenty five sentimo.'),
                _denom('50 Sentimo', years: '1975-1985', material: 'Nickel-brass', rarity: Rarity.common, status: 'Demonetized', note: 'Fifty sentimo.'),
                _denom('1 Piso', years: '1975-1985', material: 'Copper-nickel', rarity: Rarity.common, status: 'Demonetized', note: 'The first one peso coin of the new society.'),
                _denom(
                  '2 Piso',
                  years: '1975-1985',
                  material: 'Copper-nickel',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'The two peso coin, the largest of the series.',
                  children: [
                    _variant('1975 Issue', years: '1975', material: 'Copper-nickel', rarity: Rarity.scarce, status: 'Demonetized', note: 'First year, with the new society seal.'),
                  ],
                ),
              ]),
            ],
          ),
          _series(
            'New Design Series',
            'The long running series from 1985, still remembered by most Filipinos.',
            [
              _klass('Banknotes', 'Notes with the new design and the 1985 seal.', [
                _denom(
                  '5 Piso',
                  years: '1985-1994',
                  material: 'Paper',
                  rarity: Rarity.common,
                  status: 'Demonetized',
                  note: 'Five peso new design note.',
                  children: [
                    _variant('1985 Issue', years: '1985', material: 'Paper', rarity: Rarity.common, status: 'Demonetized', note: 'First year of the new design.'),
                  ],
                ),
                _denom('10 Piso', years: '1985-1994', material: 'Paper', rarity: Rarity.common, status: 'Demonetized', note: 'Ten peso new design note.'),
                _denom('20 Piso', years: '1985-1994', material: 'Paper', rarity: Rarity.common, status: 'Demonetized', note: 'Twenty peso new design note.'),
                _denom('50 Piso', years: '1985-1994', material: 'Paper', rarity: Rarity.common, status: 'Demonetized', note: 'Fifty peso new design note.'),
                _denom(
                  '100 Piso',
                  years: '1985-1994',
                  material: 'Paper',
                  rarity: Rarity.common,
                  status: 'Demonetized',
                  note: 'Hundred peso new design note.',
                  children: [
                    _variant('1985 Issue', years: '1985', material: 'Paper', rarity: Rarity.common, status: 'Demonetized', note: 'First year of the new design.'),
                    _variant('1992 Issue', years: '1992', material: 'Paper', rarity: Rarity.scarce, status: 'Demonetized', note: 'Later printing with the revised seal.'),
                  ],
                ),
              ]),
              _klass('Coins', 'Sentimo and piso coins of the new design.', [
                _denom('1 Sentimo', years: '1985-1994', material: 'Aluminum', rarity: Rarity.common, status: 'Demonetized', note: 'Aluminum sentimo.'),
                _denom('5 Sentimo', years: '1985-1994', material: 'Aluminum', rarity: Rarity.common, status: 'Demonetized', note: 'Aluminum five sentimo.'),
                _denom('10 Sentimo', years: '1985-1994', material: 'Aluminum', rarity: Rarity.common, status: 'Demonetized', note: 'Aluminum ten sentimo.'),
                _denom('25 Sentimo', years: '1985-1994', material: 'Brass', rarity: Rarity.common, status: 'Demonetized', note: 'Brass twenty five sentimo.'),
                _denom('1 Piso', years: '1985-1994', material: 'Copper-nickel', rarity: Rarity.common, status: 'Demonetized', note: 'One peso new design coin.'),
                _denom('2 Piso', years: '1985-1994', material: 'Copper-nickel', rarity: Rarity.common, status: 'Demonetized', note: 'Two peso new design coin.'),
                _denom(
                  '5 Piso',
                  years: '1985-1994',
                  material: 'Copper-nickel',
                  rarity: Rarity.scarce,
                  status: 'Demonetized',
                  note: 'Five peso coin, the largest of the series.',
                  children: [
                    _variant('1991 Issue', years: '1991', material: 'Copper-nickel', rarity: Rarity.scarce, status: 'Demonetized', note: 'Later strike with the revised reverse.'),
                  ],
                ),
              ]),
            ],
          ),
        ],
      ),
      _era(
        'Modern Republic',
        'Money from 1995 to today, from the BSP Series to the New Generation Currency.',
        Icons.auto_awesome_outlined,
        [
          _series(
            'BSP Series',
            'The Bangko Sentral series, 1995 to 2018, with the new BSP seal.',
            [
              _klass('Banknotes', 'Notes of the BSP series.', [
                _denom('5 Piso', years: '1995-2018', material: 'Paper', rarity: Rarity.common, status: 'Withdrawn', note: 'Five peso note, replaced by the NGC.'),
                _denom('10 Piso', years: '1995-2018', material: 'Paper', rarity: Rarity.common, status: 'Withdrawn', note: 'Ten peso note of the BSP series.'),
                _denom('20 Piso', years: '1995-2018', material: 'Paper', rarity: Rarity.common, status: 'Withdrawn', note: 'Twenty peso note of the BSP series.'),
                _denom('50 Piso', years: '1995-2018', material: 'Paper', rarity: Rarity.common, status: 'Withdrawn', note: 'Fifty peso note of the BSP series.'),
                _denom(
                  '100 Piso',
                  years: '1995-2018',
                  material: 'Paper',
                  rarity: Rarity.common,
                  status: 'Withdrawn',
                  note: 'Hundred peso note, later reprinted with a new seal.',
                  children: [
                    _variant('1995 Issue', years: '1995', material: 'Paper', rarity: Rarity.common, status: 'Withdrawn', note: 'First year of the BSP series.'),
                    _variant('2010 Upgraded', years: '2010', material: 'Paper', rarity: Rarity.scarce, status: 'Withdrawn', note: 'Upgraded security features before the NGC.'),
                  ],
                ),
                _denom('200 Piso', years: '1995-2018', material: 'Paper', rarity: Rarity.common, status: 'Withdrawn', note: 'Two hundred peso note.'),
                _denom('500 Piso', years: '1995-2018', material: 'Paper', rarity: Rarity.common, status: 'Withdrawn', note: 'Five hundred peso note.'),
                _denom(
                  '1000 Piso',
                  years: '1995-2018',
                  material: 'Paper',
                  rarity: Rarity.scarce,
                  status: 'Withdrawn',
                  note: 'The top note of the series.',
                  children: [
                    _variant('1995 Issue', years: '1995', material: 'Paper', rarity: Rarity.scarce, status: 'Withdrawn', note: 'First year of the series.'),
                    _variant('2010 Upgraded', years: '2010', material: 'Paper', rarity: Rarity.scarce, status: 'Withdrawn', note: 'Upgraded security features.'),
                  ],
                ),
              ]),
              _klass('Coins', 'Sentimo and piso coins of the BSP series.', [
                _denom('1 Sentimo', years: '1995-2017', material: 'Aluminum', rarity: Rarity.common, status: 'Withdrawn', note: 'Small aluminum sentimo.'),
                _denom('5 Sentimo', years: '1995-2017', material: 'Aluminum', rarity: Rarity.common, status: 'Withdrawn', note: 'Aluminum five sentimo.'),
                _denom('10 Sentimo', years: '1995-2017', material: 'Aluminum', rarity: Rarity.common, status: 'Withdrawn', note: 'Aluminum ten sentimo.'),
                _denom('25 Sentimo', years: '1995-2017', material: 'Brass', rarity: Rarity.common, status: 'Withdrawn', note: 'Brass twenty five sentimo.'),
                _denom('1 Piso', years: '1995-2017', material: 'Nickel-plated steel', rarity: Rarity.common, status: 'Withdrawn', note: 'One peso coin of the BSP series.'),
                _denom(
                  '5 Piso',
                  years: '1995-2017',
                  material: 'Nickel-plated steel',
                  rarity: Rarity.common,
                  status: 'Withdrawn',
                  note: 'Five peso coin of the BSP series.',
                  children: [
                    _variant('1995 Issue', years: '1995', material: 'Copper-nickel', rarity: Rarity.scarce, status: 'Withdrawn', note: 'First year, struck in copper-nickel.'),
                  ],
                ),
                _denom(
                  '10 Piso',
                  years: '2000-2017',
                  material: 'Nickel-plated steel',
                  rarity: Rarity.scarce,
                  status: 'Withdrawn',
                  note: 'Bi-metallic ten peso coin.',
                  children: [
                    _variant('2000 Issue', years: '2000', material: 'Bi-metallic', rarity: Rarity.scarce, status: 'Withdrawn', note: 'First year of the ten peso coin.'),
                  ],
                ),
              ]),
            ],
          ),
          _series(
            'New Generation Currency',
            'The current family, 2010 to today, with the new generation notes and coins.',
            [
              _klass('Banknotes', 'NGC notes, the money in every wallet today.', [
                _denom(
                  '20 Piso',
                  years: '2010-present',
                  material: 'Polymer',
                  rarity: Rarity.common,
                  status: 'Legal Tender',
                  note: 'The first polymer note of the series.',
                  children: [
                    _variant('2010 Issue', years: '2010', material: 'Paper', rarity: Rarity.common, status: 'Legal Tender', note: 'First paper printing of the NGC twenty.'),
                    _variant('2020 Enhanced', years: '2020', material: 'Polymer', rarity: Rarity.common, status: 'Legal Tender', note: 'Polymer note with the updated design.'),
                  ],
                ),
                _denom('50 Piso', years: '2010-present', material: 'Paper', rarity: Rarity.common, status: 'Legal Tender', note: 'NGC fifty peso note.'),
                _denom('100 Piso', years: '2010-present', material: 'Paper', rarity: Rarity.common, status: 'Legal Tender', note: 'NGC hundred peso note.'),
                _denom('200 Piso', years: '2010-present', material: 'Paper', rarity: Rarity.common, status: 'Legal Tender', note: 'NGC two hundred peso note.'),
                _denom('500 Piso', years: '2010-present', material: 'Paper', rarity: Rarity.common, status: 'Legal Tender', note: 'NGC five hundred peso note.'),
                _denom(
                  '1000 Piso',
                  years: '2010-present',
                  material: 'Paper',
                  rarity: Rarity.scarce,
                  status: 'Legal Tender',
                  note: 'The top note of the current family.',
                  children: [
                    _variant('2010 Issue', years: '2010', material: 'Paper', rarity: Rarity.scarce, status: 'Legal Tender', note: 'First NGC printing of the thousand peso note.'),
                    _variant('2020 Enhanced', years: '2020', material: 'Paper', rarity: Rarity.scarce, status: 'Legal Tender', note: 'Enhanced security features.'),
                  ],
                ),
              ]),
              _klass('Coins', 'NGC coins, including the new 20 peso piece.', [
                _denom('1 Sentimo', years: '2018-present', material: 'Nickel-plated steel', rarity: Rarity.common, status: 'Legal Tender', note: 'Small sentimo of the coin series.'),
                _denom('5 Sentimo', years: '2018-present', material: 'Nickel-plated steel', rarity: Rarity.common, status: 'Legal Tender', note: 'Five sentimo coin.'),
                _denom('10 Sentimo', years: '2018-present', material: 'Nickel-plated steel', rarity: Rarity.common, status: 'Legal Tender', note: 'Ten sentimo coin.'),
                _denom('25 Sentimo', years: '2018-present', material: 'Nickel-plated steel', rarity: Rarity.common, status: 'Legal Tender', note: 'Twenty five sentimo coin.'),
                _denom(
                  '1 Piso',
                  years: '2018-present',
                  material: 'Nickel-plated steel',
                  rarity: Rarity.common,
                  status: 'Legal Tender',
                  note: 'One peso coin, smaller than the BSP type.',
                  children: [
                    _variant('2018 Issue', years: '2018', material: 'Nickel-plated steel', rarity: Rarity.common, status: 'Legal Tender', note: 'First year of the new coin family.'),
                  ],
                ),
                _denom('5 Piso', years: '2018-present', material: 'Nickel-plated steel', rarity: Rarity.common, status: 'Legal Tender', note: 'Five peso coin.'),
                _denom(
                  '10 Piso',
                  years: '2018-present',
                  material: 'Nickel-plated steel',
                  rarity: Rarity.scarce,
                  status: 'Legal Tender',
                  note: 'Ten peso coin with the new generation design.',
                  children: [
                    _variant('2018 Issue', years: '2018', material: 'Nickel-plated steel', rarity: Rarity.scarce, status: 'Legal Tender', note: 'First year of the ten peso coin.'),
                  ],
                ),
                _denom(
                  '20 Piso',
                  years: '2019-present',
                  material: 'Bi-metallic',
                  rarity: Rarity.scarce,
                  status: 'Legal Tender',
                  note: 'The newest circulating denomination.',
                  children: [
                    _variant('2019 First Year', years: '2019', material: 'Bi-metallic', rarity: Rarity.scarce, status: 'Legal Tender', note: 'First year of the twenty peso coin.'),
                  ],
                ),
              ]),
            ],
          ),
        ],
      ),
    ];
