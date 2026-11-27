import '../format/format_utils.dart';

class CollectionSlot {
  const CollectionSlot(this.index, this.label);

  final int index;
  final String label;

  bool get is_coin => label.contains('coin');

  String get title =>
      title_case(label.startsWith('PHP') ? '$label bill' : label);

  String get display_label => title_case(label);
}

class Slots {
  Slots._();

  static const List<CollectionSlot> all = [
    CollectionSlot(0, 'PHP 1000'),
    CollectionSlot(1, 'PHP 500'),
    CollectionSlot(2, 'PHP 200'),
    CollectionSlot(3, 'PHP 100'),
    CollectionSlot(4, 'PHP 50'),
    CollectionSlot(5, 'PHP 20'),
    CollectionSlot(6, '20 peso coin'),
    CollectionSlot(7, '10 peso coin'),
    CollectionSlot(8, '5 peso coin'),
    CollectionSlot(9, '1 peso coin'),
    CollectionSlot(10, 'Commemorative'),
    CollectionSlot(11, 'Error / misprint'),
  ];

  static const List<String> conditions = [
    'Uncirculated',
    'Almost uncirculated',
    'Very fine',
    'Fine',
    'Very good',
    'Good',
    'Circulated',
  ];

  static List<String> get labels => all.map((slot) => slot.label).toList();

  static int index_of(String label) {
    final found = all.indexWhere((slot) => slot.label == label);
    return found < 0 ? 0 : found;
  }
}
