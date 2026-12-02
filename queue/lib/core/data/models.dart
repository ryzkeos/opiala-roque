int _int(dynamic value) => (value as num).toInt();

int? _int_or_null(dynamic value) =>
    value == null ? null : (value as num).toInt();

String _text(dynamic value) => value?.toString() ?? '';

class Slots {
  static const List<String> titles = [
    'PHP 1000 Bill',
    'PHP 500 Bill',
    'PHP 200 Bill',
    'PHP 100 Bill',
    'PHP 50 Bill',
    'PHP 20 Bill',
    '20 Peso Coin',
    '10 Peso Coin',
    '5 Peso Coin',
    '1 Peso Coin',
    'Commemorative',
    'Error / Misprint',
  ];

  static const List<int> cells = [6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 12, 12];
}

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

  final int id;
  final String full_name;
  final String email;
  final String mobile;
  final String? avatar;
  final bool has_avatar;

  factory AppUser.from_json(Map<String, dynamic> json) {
    final avatar = json['avatar'];
    return AppUser(
      id: _int(json['id']),
      full_name: _text(json['full_name']),
      email: _text(json['email']),
      mobile: _text(json['mobile']),
      avatar: avatar is String && avatar.isNotEmpty ? avatar : null,
      has_avatar: json['has_avatar'] == true,
    );
  }
}

class Session {
  const Session({required this.token, required this.user});

  final String token;
  final AppUser user;

  factory Session.from_json(Map<String, dynamic> json) {
    return Session(
      token: _text(json['token']),
      user: AppUser.from_json(json['user'] as Map<String, dynamic>),
    );
  }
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
  });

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

  bool get is_swap => offer == 'swap';

  bool has_photo(PhotoSide side) {
    return side == PhotoSide.front ? has_front_photo : has_back_photo;
  }

  factory Item.from_json(Map<String, dynamic> json) {
    return Item(
      id: _int(json['id']),
      owner_id: _int(json['owner_id']),
      owner_name: _text(json['owner_name']),
      denomination: _text(json['denomination']),
      slot_index: _int(json['slot_index']),
      series: _text(json['series']),
      year: _int(json['year']),
      condition: _text(json['condition']),
      price: _int(json['price']),
      offer: _text(json['offer']),
      serial: _text(json['serial']),
      notes: _text(json['notes']),
      is_rare: json['is_rare'] == true,
      line_length: _int(json['line_length']),
      has_front_photo: json['has_front_photo'] == true,
      has_back_photo: json['has_back_photo'] == true,
    );
  }
}

enum EntryStatus {
  waiting,
  turn,
  availed,
  done,
  left,
  expired,
  closed,
  rejected;

  static EntryStatus parse(String value) {
    return EntryStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => EntryStatus.closed,
    );
  }

  bool get is_live => this == waiting || this == turn;
}

class Entry {
  const Entry({
    required this.id,
    required this.item_id,
    required this.status,
    required this.joined_at,
    this.turn_at,
    this.turn_until,
  });

  final int id;
  final int item_id;
  final EntryStatus status;
  final int joined_at;
  final int? turn_at;
  final int? turn_until;

  factory Entry.from_json(Map<String, dynamic> json) {
    return Entry(
      id: _int(json['id']),
      item_id: _int(json['item_id']),
      status: EntryStatus.parse(_text(json['status'])),
      joined_at: _int(json['joined_at']),
      turn_at: _int_or_null(json['turn_at']),
      turn_until: _int_or_null(json['turn_until']),
    );
  }
}

class LineInfo {
  const LineInfo({
    required this.length,
    required this.my_entry,
    required this.position,
    required this.turn_hours,
  });

  final int length;
  final Entry? my_entry;
  final int? position;
  final int turn_hours;

  bool get has_turn => my_entry?.status == EntryStatus.turn;

  bool get is_waiting => my_entry?.status == EntryStatus.waiting;

  bool get has_availed => my_entry?.status == EntryStatus.availed;

  bool get is_live => my_entry?.status.is_live ?? false;

  factory LineInfo.from_json(Map<String, dynamic> json) {
    final entry = json['my_entry'];
    return LineInfo(
      length: _int(json['length']),
      my_entry: entry is Map<String, dynamic> ? Entry.from_json(entry) : null,
      position: _int_or_null(json['position']),
      turn_hours: _int(json['turn_hours']),
    );
  }
}

class ItemDetail {
  const ItemDetail({required this.item, required this.line});

  final Item item;
  final LineInfo line;

  factory ItemDetail.from_json(Map<String, dynamic> json) {
    return ItemDetail(
      item: Item.from_json(json['item'] as Map<String, dynamic>),
      line: LineInfo.from_json(json['line'] as Map<String, dynamic>),
    );
  }
}

class MyLine {
  const MyLine({
    required this.entry,
    required this.position,
    required this.item,
  });

  final Entry entry;
  final int? position;
  final Item item;

  factory MyLine.from_json(Map<String, dynamic> json) {
    return MyLine(
      entry: Entry.from_json(json),
      position: _int_or_null(json['position']),
      item: Item.from_json(json['item'] as Map<String, dynamic>),
    );
  }
}

class OwnerEntry {
  const OwnerEntry({
    required this.entry,
    required this.person_name,
    required this.position,
    this.person_avatar,
    this.has_avatar = false,
    this.person_id = 0,
    this.message = '',
    this.offer = 0,
  });

  final Entry entry;
  final String person_name;
  final int? position;
  final String? person_avatar;
  final bool has_avatar;
  final int person_id;
  final String message;
  final int offer;

  factory OwnerEntry.from_json(Map<String, dynamic> json) {
    final avatar = json['person_avatar'];
    return OwnerEntry(
      entry: Entry.from_json(json),
      person_name: _text(json['person_name']),
      position: _int_or_null(json['position']),
      person_avatar: avatar is String && avatar.isNotEmpty ? avatar : null,
      has_avatar: json['has_avatar'] == true,
      person_id: _int_or_null(json['person_id'] ?? json['user_id']) ?? 0,
      message: _text(json['message']),
      offer: _int_or_null(json['offer']) ?? 0,
    );
  }
}

class OwnerLine {
  const OwnerLine({
    required this.item,
    required this.entries,
    this.reserved_name,
  });

  final Item item;
  final List<OwnerEntry> entries;
  final String? reserved_name;

  int get live_count => entries.where((e) => e.entry.status.is_live).length;

  factory OwnerLine.from_json(Map<String, dynamic> json) {
    final raw = json['entries'];
    final reserved = json['reserved_name'];
    return OwnerLine(
      item: Item.from_json(json['item'] as Map<String, dynamic>),
      entries: [
        if (raw is List)
          for (final entry in raw)
            OwnerEntry.from_json(entry as Map<String, dynamic>),
      ],
      reserved_name: reserved is String && reserved.isNotEmpty ? reserved : null,
    );
  }
}
