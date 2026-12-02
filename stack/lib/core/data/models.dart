import '../format/format_utils.dart';

int as_int(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

String as_text(Object? value) {
  if (value is String) return value;
  if (value == null) return '';
  return value.toString();
}

bool as_bool(Object? value) => value == true || value == 1;

Map<String, dynamic> as_map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Object?> as_list(Object? value) => value is List ? value : const [];

enum PhotoSide { front, back }

class AppUser {
  const AppUser({
    required this.id,
    required this.full_name,
    required this.email,
    required this.mobile,
    this.avatar,
    this.has_avatar = false,
  });

  factory AppUser.from_json(Object? raw) {
    final map = as_map(raw);
    final avatar = map['avatar'];
    return AppUser(
      id: as_int(map['id']),
      full_name: as_text(map['full_name']),
      email: as_text(map['email']),
      mobile: as_text(map['mobile']),
      avatar: avatar is String && avatar.isNotEmpty ? avatar : null,
      has_avatar: map['has_avatar'] == true,
    );
  }

  final int id;
  final String full_name;
  final String email;
  final String mobile;
  final String? avatar;
  final bool has_avatar;
}

class Item {
  const Item({
    required this.id,
    required this.owner_id,
    required this.owner_name,
    required this.denomination,
    required this.slot_index,
    required this.series,
    required this.year,
    required this.condition,
    required this.price,
    required this.offer,
    required this.serial,
    required this.notes,
    required this.is_rare,
    required this.line_length,
    required this.has_front_photo,
    required this.has_back_photo,
    required this.status,
    required this.cell_index,
  });

  factory Item.from_json(Object? raw) {
    final map = as_map(raw);
    final status = as_text(map['status']);
    return Item(
      id: as_int(map['id']),
      owner_id: as_int(map['owner_id']),
      owner_name: as_text(map['owner_name']),
      denomination: as_text(map['denomination']),
      slot_index: as_int(map['slot_index']),
      series: as_text(map['series']),
      year: as_int(map['year']),
      condition: as_text(map['condition']),
      price: as_int(map['price']),
      offer: as_text(map['offer']),
      serial: as_text(map['serial']),
      notes: as_text(map['notes']),
      is_rare: as_bool(map['is_rare']),
      line_length: as_int(map['line_length']),
      has_front_photo: as_bool(map['has_front_photo']),
      has_back_photo: as_bool(map['has_back_photo']),
      status: status == 'active' ? 'active' : 'collected',
      cell_index: as_int(map['cell_index']),
    );
  }

  final int id;
  final int owner_id;
  final String owner_name;
  final String denomination;
  final int slot_index;
  final String series;
  final int year;
  final String condition;
  final int price;
  final String offer;
  final String serial;
  final String notes;
  final bool is_rare;
  final int line_length;
  final bool has_front_photo;
  final bool has_back_photo;
  final String status;
  final int cell_index;

  bool get is_active => status == 'active';

  bool get is_swap => offer == 'swap';

  String get headline => year > 0
      ? '${title_case(denomination)} - $year'
      : title_case(denomination);

  String get status_text => is_active ? 'Listed' : 'Collected';

  String get price_text {
    if (is_swap) return 'For Swap';
    if (!is_active || price <= 0) return 'In Collection';
    return format_php(price);
  }

  bool has_photo(PhotoSide side) =>
      side == PhotoSide.front ? has_front_photo : has_back_photo;
}

class Collector {
  const Collector({
    required this.id,
    required this.full_name,
    required this.is_me,
    required this.filled_cells,
    required this.total_cells,
    required this.collected,
    required this.listed,
    required this.sold,
    required this.rare,
    required this.member_since,
  });

  factory Collector.from_json(Object? raw) {
    final map = as_map(raw);
    return Collector(
      id: as_int(map['id']),
      full_name: as_text(map['full_name']),
      is_me: as_bool(map['is_me']),
      filled_cells: as_int(map['filled_cells']),
      total_cells: as_int(map['total_cells']),
      collected: as_int(map['collected']),
      listed: as_int(map['listed']),
      sold: as_int(map['sold']),
      rare: as_int(map['rare']),
      member_since: as_int(map['member_since']),
    );
  }

  final int id;
  final String full_name;
  final bool is_me;
  final int filled_cells;
  final int total_cells;
  final int collected;
  final int listed;
  final int sold;
  final int rare;
  final int member_since;

  double get progress => total_cells <= 0
      ? 0
      : (filled_cells / total_cells).clamp(0, 1).toDouble();
}

class SlotSummary {
  const SlotSummary({
    required this.slot_index,
    required this.denomination,
    required this.cell_count,
    required this.filled,
    required this.listed,
  });

  factory SlotSummary.from_json(Object? raw) {
    final map = as_map(raw);
    return SlotSummary(
      slot_index: as_int(map['slot_index']),
      denomination: as_text(map['denomination']),
      cell_count: as_int(map['cell_count']),
      filled: as_int(map['filled']),
      listed: as_int(map['listed']),
    );
  }

  final int slot_index;
  final String denomination;
  final int cell_count;
  final int filled;
  final int listed;

  String get title => title_case(denomination);

  double get progress =>
      cell_count <= 0 ? 0 : (filled / cell_count).clamp(0, 1).toDouble();
}

class Cell {
  const Cell(
      {required this.cell_index, required this.label, required this.item});

  factory Cell.from_json(Object? raw) {
    final map = as_map(raw);
    final item = map['item'];
    return Cell(
      cell_index: as_int(map['cell_index']),
      label: as_text(map['label']),
      item: item == null ? null : Item.from_json(item),
    );
  }

  final int cell_index;
  final String label;
  final Item? item;
}

class CollectorsPage {
  const CollectorsPage({required this.collectors, required this.total});

  factory CollectorsPage.from_json(Object? raw) {
    final map = as_map(raw);
    return CollectorsPage(
      collectors: as_list(map['collectors']).map(Collector.from_json).toList(),
      total: as_int(map['total']),
    );
  }

  final List<Collector> collectors;
  final int total;
}

class Collection {
  const Collection({required this.collector, required this.slots});

  factory Collection.from_json(Object? raw) {
    final map = as_map(raw);
    return Collection(
      collector: Collector.from_json(map['collector']),
      slots: as_list(map['slots']).map(SlotSummary.from_json).toList(),
    );
  }

  final Collector collector;
  final List<SlotSummary> slots;
}

class SlotView {
  const SlotView({required this.slot, required this.cells});

  factory SlotView.from_json(Object? raw) {
    final map = as_map(raw);
    final cells = as_list(map['cells']).map(Cell.from_json).toList()
      ..sort((a, b) => a.cell_index.compareTo(b.cell_index));
    return SlotView(slot: SlotSummary.from_json(map['slot']), cells: cells);
  }

  final SlotSummary slot;
  final List<Cell> cells;
}
