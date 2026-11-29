import '../format/format_utils.dart';

class CollectionSlot {
  const CollectionSlot(this.index, this.label, this.series);

  final int index;
  final String label;
  final List<String> series;

  bool get is_coin => label.contains('coin');

  int get cell_count => series.length;

  String get title =>
      title_case(label.startsWith('PHP') ? '$label bill' : label);

  String get display_label => title_case(label);
}

class Slots {
  Slots._();

  static const List<String> bill_series = [
    'English',
    'Pilipino',
    'Ang Bagong Lipunan',
    'New Design',
    'New Generation',
    'Polymer',
  ];

  static const List<String> coin_series = [
    'Pilipino',
    'Ang Bagong Lipunan',
    'Flora and Fauna',
    'BSP',
    'New Generation Coin',
  ];

  static const List<String> special_cells = [
    'Cell 1',
    'Cell 2',
    'Cell 3',
    'Cell 4',
    'Cell 5',
    'Cell 6',
    'Cell 7',
    'Cell 8',
    'Cell 9',
    'Cell 10',
    'Cell 11',
    'Cell 12',
  ];

  static const List<CollectionSlot> all = [
    CollectionSlot(0, 'PHP 1000', bill_series),
    CollectionSlot(1, 'PHP 500', bill_series),
    CollectionSlot(2, 'PHP 200', bill_series),
    CollectionSlot(3, 'PHP 100', bill_series),
    CollectionSlot(4, 'PHP 50', bill_series),
    CollectionSlot(5, 'PHP 20', bill_series),
    CollectionSlot(6, '20 peso coin', coin_series),
    CollectionSlot(7, '10 peso coin', coin_series),
    CollectionSlot(8, '5 peso coin', coin_series),
    CollectionSlot(9, '1 peso coin', coin_series),
    CollectionSlot(10, 'Commemorative', special_cells),
    CollectionSlot(11, 'Error / misprint', special_cells),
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

  static int get total_cells =>
      all.fold<int>(0, (total, slot) => total + slot.cell_count);

  static int index_of(String label) {
    final found = all.indexWhere((slot) => slot.label == label);
    return found < 0 ? 0 : found;
  }

  static int cell_key(int slot_index, int series_index) =>
      slot_index * 100 + series_index;

  static bool is_valid_cell(int slot_index, int series_index) {
    if (slot_index < 0 || slot_index >= all.length) return false;
    return series_index >= 0 && series_index < all[slot_index].cell_count;
  }

  static String cell_name(int slot_index, int series_index) {
    if (!is_valid_cell(slot_index, series_index)) return 'Unknown';
    return all[slot_index].series[series_index];
  }

  static String cell_tag(int slot_index, int series_index) =>
      '[$slot_index][$series_index]';

  static int series_match(int slot_index, String series) {
    if (slot_index < 0 || slot_index >= all.length) return -1;
    final needle = series.trim().toLowerCase();
    if (needle.isEmpty) return -1;
    final names = all[slot_index].series;
    for (var i = 0; i < names.length; i++) {
      final name = names[i].toLowerCase();
      if (needle == name || needle.contains(name) || name.contains(needle)) {
        return i;
      }
    }
    return -1;
  }
}
