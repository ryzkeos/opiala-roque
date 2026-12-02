import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../db/app_database.dart';
import '../security/password_hasher.dart';
import '../storage/photo_store.dart';
import 'mock_art.dart';
import 'models.dart';
import 'slots.dart';

class MockSummary {
  const MockSummary({
    required this.accounts,
    required this.items,
    required this.listed,
    required this.chats,
    required this.orders,
    required this.queue,
  });

  final int accounts;
  final int items;
  final int listed;
  final int chats;
  final int orders;
  final int queue;

  bool get is_empty => accounts == 0 && items == 0;
}

class MockAccount {
  const MockAccount(this.name, this.email);

  final String name;
  final String email;
}

class _Person {
  const _Person(this.name, this.email, this.mobile, this.place, this.lat, this.lng);

  final String name;
  final String email;
  final String mobile;
  final String place;
  final double lat;
  final double lng;
}

class _Row {
  _Row({
    required this.owner,
    required this.slot,
    required this.cell,
    required this.series,
    required this.year,
    required this.condition,
    required this.price,
    required this.offer,
    required this.serial,
    required this.notes,
    required this.rare,
    required this.status,
    required this.views,
    required this.days,
  });

  int owner;
  int slot;
  int cell;
  String series;
  int year;
  String condition;
  int price;
  String offer;
  String serial;
  String notes;
  bool rare;
  String status;
  int views;
  int days;
  String? front;
  String? back;
  int id = 0;

  String get denomination => Slots.all[slot].label;
  String get label => '$denomination ($year)';
}

class _Sale {
  _Sale(this.seller, this.buyer, this.sold, this.copy);

  final int seller;
  final int buyer;
  final _Row sold;
  final _Row copy;
}

class MockData {
  MockData(this._db, this._notify);

  final Database _db;
  final void Function() _notify;

  static const String domain = 'mock.local';
  static const String password = 'mock1234';
  static const String admin_place = 'Valenzuela City Hall';

  static const int _admin = 10;
  static const int _hour = 3600000;
  static const int _day = 86400000;

  static const List<_Person> _people = [
    _Person('Maria Santos', 'maria.santos@mock.local', '09171110001', 'Karuhatan Plaza', 14.6965, 120.9905),
    _Person('Jose Reyes', 'jose.reyes@mock.local', '09171110002', 'Malinta Interchange', 14.7078, 120.9697),
    _Person('Ana Dela Cruz', 'ana.delacruz@mock.local', '09171110003', 'Marulas Market', 14.6852, 120.9770),
    _Person('Carlo Mendoza', 'carlo.mendoza@mock.local', '09171110004', 'Gen. T. de Leon Hall', 14.7157, 120.9887),
    _Person('Liza Bautista', 'liza.bautista@mock.local', '09171110005', 'Dalandanan Hall', 14.7016, 120.9547),
    _Person('Mark Villanueva', 'mark.villanueva@mock.local', '09171110006', 'Maysan Market', 14.7034, 120.9724),
    _Person('Grace Ramos', 'grace.ramos@mock.local', '09171110007', 'Ugong Junction', 14.7012, 121.0044),
    _Person('Paolo Garcia', 'paolo.garcia@mock.local', '09171110008', 'Paso de Blas Corner', 14.7119, 120.9965),
    _Person('Rina Aquino', 'rina.aquino@mock.local', '09171110009', 'Lingunan Chapel', 14.7200, 120.9620),
    _Person('Ben Castillo', 'ben.castillo@mock.local', '09171110010', 'Mapulang Lupa Park', 14.7230, 120.9780),
  ];

  static const Map<int, List<int>> _allowed = {
    0: [3, 4, 5],
    1: [3, 4, 5],
    2: [3, 4, 5],
    3: [0, 1, 2, 3, 4, 5],
    4: [0, 1, 2, 3, 4],
    5: [0, 1, 2, 3, 4],
    6: [4],
    7: [1, 3, 4],
    8: [1, 3, 4],
    9: [0, 1, 2, 3, 4],
  };

  static const Map<String, (int, int)> _bill_years = {
    'English': (1951, 1968),
    'Pilipino': (1969, 1973),
    'Ang Bagong Lipunan': (1973, 1985),
    'New Design': (1985, 1994),
    'New Generation': (2010, 2019),
    'Polymer': (2022, 2025),
  };

  static const Map<String, (int, int)> _coin_years = {
    'Pilipino': (1975, 1982),
    'Ang Bagong Lipunan': (1983, 1990),
    'Flora and Fauna': (1983, 1994),
    'BSP': (1995, 2016),
    'New Generation Coin': (2017, 2022),
  };

  static const List<String> _commemoratives = [
    'Rizal Birth Anniversary',
    'Papal Visit',
    'Centennial of Independence',
    'ASEAN Summit',
    'Bonifacio Sesquicentennial',
    'Mabini Anniversary',
    'Manila Galleon',
    'Philippine Centennial',
    'EDSA Anniversary',
    'Rizal Sesquicentennial',
    'Del Pilar Anniversary',
    'Aguinaldo Anniversary',
  ];

  static const List<String> _errors = [
    'Inverted Serial',
    'Offset Print',
    'Missing Ink',
    'Double Print',
    'Cutting Error',
    'Gutter Fold',
    'Mismatched Serial',
    'Misaligned Cut',
    'Ink Smear',
    'Blank Back',
    'Color Shift',
    'Folded Corner',
  ];

  static const List<String> _notes = [
    'Sharp corners and original crispness.',
    'Kept in a sleeve since it was received.',
    'Light fold on the center, no tears.',
    'Bright colors, no stains.',
    'From an old family collection.',
    'Low serial number.',
  ];

  static const List<int> _base_prices = [
    1500, 900, 600, 350, 250, 150, 90, 60, 40, 30, 300, 1200,
  ];

  static const List<double> _age = [4.0, 3.2, 2.6, 1.8, 1.0, 0.8];
  static const List<double> _condition_factor = [
    1.0, 0.85, 0.7, 0.6, 0.5, 0.45, 0.4,
  ];

  Future<MockSummary> summary() async {
    Future<int> count(String sql) async =>
        Sqflite.firstIntValue(await _db.rawQuery(sql)) ?? 0;
    const mock_items = 'SELECT id FROM listings WHERE is_mock = 1';
    return MockSummary(
      accounts: await count(
        "SELECT COUNT(*) FROM users WHERE email LIKE '%@$domain'",
      ),
      items: await count('SELECT COUNT(*) FROM listings WHERE is_mock = 1'),
      listed: await count(
        "SELECT COUNT(*) FROM listings WHERE is_mock = 1 AND status = 'active'",
      ),
      chats: await count(
        'SELECT COUNT(*) FROM threads WHERE listing_id IN ($mock_items)',
      ),
      orders: await count(
        'SELECT COUNT(*) FROM orders WHERE listing_id IN ($mock_items)',
      ),
      queue: await count(
        "SELECT COUNT(*) FROM line_entries WHERE status IN ('waiting', 'turn', 'availed') AND listing_id IN ($mock_items)",
      ),
    );
  }

  Future<List<MockAccount>> accounts() async {
    final rows = await _db.query(
      'users',
      columns: ['full_name', 'email'],
      where: "email LIKE '%@$domain'",
      orderBy: 'id ASC',
    );
    return [
      for (final row in rows)
        MockAccount(as_text(row['full_name']), as_text(row['email'])),
    ];
  }

  Future<int> reset({bool notify = true}) async {
    final photos = <String>[];
    final listing_rows = await _db.query(
      'listings',
      columns: ['front_photo', 'back_photo'],
      where: 'is_mock = 1',
    );
    for (final row in listing_rows) {
      for (final key in ['front_photo', 'back_photo']) {
        final name = row[key] as String?;
        if (name != null && name.isNotEmpty) photos.add(name);
      }
    }
    final message_rows = await _db.rawQuery(
      'SELECT photo FROM messages WHERE photo IS NOT NULL AND thread_id IN (SELECT t.id FROM threads t JOIN listings l ON l.id = t.listing_id WHERE l.is_mock = 1)',
    );
    for (final row in message_rows) {
      final name = row['photo'] as String?;
      if (name != null && name.isNotEmpty) photos.add(name);
    }
    var removed = 0;
    await _db.transaction((txn) async {
      await txn.delete('listings', where: 'is_mock = 1');
      removed = await txn.delete(
        'users',
        where: "email LIKE '%@$domain'",
      );
      await txn.delete(
        'places',
        where:
            'label = ? AND user_id IN (SELECT id FROM users WHERE email = ?)',
        whereArgs: [admin_place, AppDatabase.admin_email],
      );
    });
    for (final name in photos) {
      await PhotoStore.delete(name);
    }
    if (notify) _notify();
    return removed;
  }

  Future<Set<int>> _admin_cells(int admin_id) async {
    final rows = await _db.query(
      'listings',
      columns: ['slot_index', 'series_index'],
      where: "seller_id = ? AND status != 'sold'",
      whereArgs: [admin_id],
    );
    return {
      for (final row in rows)
        Slots.cell_key(as_int(row['slot_index']), as_int(row['series_index'])),
    };
  }

  int _pick_slot(Random random) {
    const pool = [0, 1, 2, 3, 3, 4, 4, 5, 5, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11];
    return pool[random.nextInt(pool.length)];
  }

  int _pick_cell(int slot, Random random) {
    final allowed = _allowed[slot];
    if (allowed != null) return allowed[random.nextInt(allowed.length)];
    return random.nextInt(Slots.all[slot].cell_count);
  }

  int _price(int slot, int cell, int condition, bool rare) {
    var value = _base_prices[slot].toDouble();
    if (Slots.all[slot].has_series_options) value *= _age[cell.clamp(0, 5).toInt()];
    value *= _condition_factor[condition];
    if (rare) value *= 2.5;
    final rounded = (value / 10).round() * 10;
    return rounded < 20 ? 20 : rounded;
  }

  _Row _make_row(
    int owner,
    int slot,
    int cell,
    Random random, {
    required bool active,
    bool swap = false,
  }) {
    final info = Slots.all[slot];
    late String series;
    late int year;
    if (info.has_series_options) {
      series = info.series_options[cell];
      final range = (info.is_coin ? _coin_years : _bill_years)[series]!;
      year = range.$1 + random.nextInt(range.$2 - range.$1 + 1);
    } else if (slot == 10) {
      series = _commemoratives[cell % _commemoratives.length];
      year = 1996 + random.nextInt(28);
    } else {
      series = _errors[cell % _errors.length];
      year = 1985 + random.nextInt(40);
    }
    const mix = [0, 0, 0, 1, 1, 2, 2, 3, 4, 5, 6];
    final condition_index = mix[random.nextInt(mix.length)];
    final rare = slot == 11 || random.nextInt(9) == 0;
    final is_bill = slot < 6 || slot == 11;
    String letter() => String.fromCharCode(65 + random.nextInt(26));
    final serial = is_bill
        ? '${letter()}${letter()} ${(100000 + random.nextInt(900000))}'
        : '';
    final note = random.nextBool() ? _notes[random.nextInt(_notes.length)] : '';
    return _Row(
      owner: owner,
      slot: slot,
      cell: cell,
      series: series,
      year: year,
      condition: Slots.conditions[condition_index],
      price: active && !swap ? _price(slot, cell, condition_index, rare) : 0,
      offer: swap ? 'swap' : 'sale',
      serial: serial,
      notes: note,
      rare: rare,
      status: active ? 'active' : 'collected',
      views: active ? 5 + random.nextInt(75) : 0,
      days: 1 + random.nextInt(70),
    );
  }

  List<_Row> _plan_owner(
    int owner,
    int count,
    Random random,
    Set<int> taken,
  ) {
    final rows = <_Row>[];
    var guard = 0;
    while (rows.length < count && guard < count * 40) {
      guard++;
      final slot = _pick_slot(random);
      final cell = _pick_cell(slot, random);
      if (!taken.add(Slots.cell_key(slot, cell))) continue;
      final index = rows.length;
      final active = owner == _admin
          ? index < 4
          : (index < 3 || random.nextInt(4) == 0);
      final swap = active && index == (owner == _admin ? 3 : 2);
      rows.add(_make_row(owner, slot, cell, random, active: active, swap: swap));
    }
    return rows;
  }

  void _unique_year(List<_Row> rows, _Row row, int buyer) {
    bool clash() => rows.any(
      (other) =>
          !identical(other, row) &&
          other.owner == buyer &&
          other.status != 'sold' &&
          other.slot == row.slot &&
          other.series == row.series &&
          other.year == row.year,
    );
    var guard = 0;
    while (clash() && guard < 10) {
      row.year -= 1;
      guard++;
    }
  }

  _Row _nth(List<_Row> rows, int owner, int nth, {bool sale = true}) {
    final list = rows
        .where(
          (row) =>
              row.owner == owner &&
              row.status == 'active' &&
              (!sale || row.offer == 'sale'),
        )
        .toList();
    return list[nth];
  }

  Future<String> _photo(_Row row, bool front) async {
    final bytes = await MockArt.render(
      slot_index: row.slot,
      series: row.series,
      year: row.year,
      serial: row.serial,
      front: front,
    );
    return PhotoStore.save_bytes(bytes);
  }

  Map<String, Object?> _listing_map(_Row row, int seller_id, int now) {
    final created = now - row.days * _day;
    return {
      'seller_id': seller_id,
      'denomination': row.denomination,
      'slot_index': row.slot,
      'series_index': row.cell,
      'year': row.year,
      'series': row.series,
      'item_condition': row.condition,
      'price': row.price,
      'offer': row.offer,
      'serial': row.serial,
      'notes': row.notes,
      'is_rare': row.rare ? 1 : 0,
      'status': row.status,
      'views': row.views,
      'front_photo': row.front,
      'back_photo': row.back,
      'is_mock': 1,
      'created_at': created,
      'updated_at': created,
    };
  }

  Future<int> _thread(
    DatabaseExecutor db,
    _Row row,
    int seller_id,
    int buyer_id,
    int at,
  ) {
    return db.insert('threads', {
      'listing_id': row.id,
      'buyer_id': buyer_id,
      'seller_id': seller_id,
      'created_at': at,
      'last_message': '',
      'last_at': at,
      'buyer_unread': 0,
      'seller_unread': 0,
    });
  }

  Future<void> _talk(
    DatabaseExecutor db,
    int thread,
    int buyer_id,
    int seller_id,
    List<(bool, String)> lines,
    int start,
  ) async {
    var at = start;
    var last = '';
    var from_buyer = true;
    for (final line in lines) {
      at += 4 * 60000;
      await db.insert('messages', {
        'thread_id': thread,
        'sender_id': line.$1 ? buyer_id : seller_id,
        'body': line.$2,
        'photo': null,
        'created_at': at,
      });
      last = line.$2;
      from_buyer = line.$1;
    }
    await db.update(
      'threads',
      {
        'last_message': last,
        'last_at': at,
        'buyer_unread': from_buyer ? 0 : 1,
        'seller_unread': from_buyer ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [thread],
    );
  }

  Future<void> _order(
    DatabaseExecutor db,
    _Row row,
    int buyer_id,
    String status,
    int at,
  ) {
    return db.insert('orders', {
      'listing_id': row.id,
      'buyer_id': buyer_id,
      'status': status,
      'created_at': at,
      'updated_at': at + 20 * 60000,
    });
  }

  Future<void> _line(
    DatabaseExecutor db,
    _Row row,
    int user_id,
    String status,
    int at,
    String message,
    int offer, {
    int? turn_at,
    int? turn_until,
  }) {
    return db.insert('line_entries', {
      'listing_id': row.id,
      'user_id': user_id,
      'status': status,
      'joined_at': at,
      'turn_at': turn_at,
      'turn_until': turn_until,
      'updated_at': at,
      'message': message,
      'offer': offer,
    });
  }

  List<(bool, String)> _pending_talk(_Row row, String place) => [
    (true, 'Hi! I would like to avail the ${row.label}.'),
    (false, 'Hello! Yes, it is still available.'),
    (true, 'Great. Can we meet at $place?'),
    (false, 'Sure. I am free this weekend afternoon.'),
  ];

  List<(bool, String)> _paid_talk(_Row row, String place) => [
    ..._pending_talk(row, place),
    (false, 'Payment confirmed.'),
    (true, 'Thank you! See you at the meeting point.'),
  ];

  List<(bool, String)> _sold_talk(_Row row, String place) => [
    ..._paid_talk(row, place),
    (false, 'Marked as sold. It is now in the buyer\'s collection. Thank you!'),
    (true, 'Thank you! Great item.'),
  ];

  List<(bool, String)> _inquiry_talk(_Row row) => [
    (true, 'Hi! Is the ${row.label} still available?'),
    (false, 'Yes, it is. The condition is ${row.condition.toLowerCase()}.'),
    (true, 'Can I see more photos?'),
    (false, 'Please check the front and back photos in the listing.'),
  ];

  Future<MockSummary> generate({void Function(String step)? on_step}) async {
    void step(String text) => on_step?.call(text);
    step('Clearing Old Mockups');
    await reset(notify: false);
    final admin_rows = await _db.query(
      'users',
      columns: ['id'],
      where: 'email = ?',
      whereArgs: [AppDatabase.admin_email],
      limit: 1,
    );
    if (admin_rows.isEmpty) {
      throw StateError('The admin account is missing.');
    }
    final admin_id = as_int(admin_rows.first['id']);
    final random = Random(2026);

    step('Planning Collections');
    final taken = <int, Set<int>>{_admin: await _admin_cells(admin_id)};
    final rows = <_Row>[];
    for (var owner = 0; owner < _people.length; owner++) {
      taken[owner] = <int>{};
      rows.addAll(_plan_owner(owner, 8 + random.nextInt(5), random, taken[owner]!));
    }
    rows.addAll(_plan_owner(_admin, 8, random, taken[_admin]!));

    final pending = <(int, int, int)>[
      (0, 0, 4), (1, 0, _admin), (2, 0, 5), (_admin, 0, 6),
    ];
    final paid = <(int, int, int)>[(3, 0, 8), (_admin, 1, 9), (4, 0, 1)];
    for (final entry in [...pending, ...paid]) {
      _unique_year(rows, _nth(rows, entry.$1, entry.$2), entry.$3);
    }

    final sales = <_Sale>[];
    for (final pair in const [
      (1, 3), (2, 7), (_admin, 5), (8, _admin), (0, 9),
    ]) {
      final seller = pair.$1;
      final buyer = pair.$2;
      for (var attempt = 0; attempt < 40; attempt++) {
        final slot = _pick_slot(random);
        var buyer_cell = -1;
        for (var i = 0; i < Slots.all[slot].cell_count; i++) {
          if (!taken[buyer]!.contains(Slots.cell_key(slot, i))) {
            buyer_cell = i;
            break;
          }
        }
        if (buyer_cell < 0) continue;
        final sold = _make_row(
          seller, slot, _pick_cell(slot, random), random, active: true,
        );
        sold.status = 'sold';
        sold.days = 12 + random.nextInt(40);
        _unique_year(rows, sold, buyer);
        final copy = _Row(
          owner: buyer,
          slot: slot,
          cell: buyer_cell,
          series: sold.series,
          year: sold.year,
          condition: sold.condition,
          price: 0,
          offer: 'sale',
          serial: sold.serial,
          notes: sold.notes,
          rare: sold.rare,
          status: 'collected',
          views: 0,
          days: sold.days - 5 < 1 ? 1 : sold.days - 5,
        );
        taken[buyer]!.add(Slots.cell_key(slot, buyer_cell));
        sales.add(_Sale(seller, buyer, sold, copy));
        break;
      }
    }

    final photo_rows = [...rows, ...sales.map((sale) => sale.sold)];
    final created_photos = <String>[];
    final hashes = <String>[];
    final salts = <String>[];
    try {
      var done = 0;
      for (final row in photo_rows) {
        done++;
        step('Rendering Photos $done/${photo_rows.length}');
        row.front = await _photo(row, true);
        row.back = await _photo(row, false);
        created_photos.addAll([row.front!, row.back!]);
      }
      for (final sale in sales) {
        sale.copy.front = await PhotoStore.copy(sale.sold.front);
        sale.copy.back = await PhotoStore.copy(sale.sold.back);
        for (final name in [sale.copy.front, sale.copy.back]) {
          if (name != null) created_photos.add(name);
        }
      }
      step('Creating Accounts');
      for (var i = 0; i < _people.length; i++) {
        final salt = PasswordHasher.new_salt();
        salts.add(salt);
        hashes.add(PasswordHasher.hash(password, salt));
        await Future<void>.delayed(Duration.zero);
      }
      step('Writing Database');
      final now = DateTime.now().millisecondsSinceEpoch;
      await _db.transaction((txn) async {
        final ids = <int>[];
        for (var i = 0; i < _people.length; i++) {
          final person = _people[i];
          final id = await txn.insert('users', {
            'full_name': person.name,
            'email': person.email,
            'mobile': person.mobile,
            'salt': salts[i],
            'password_hash': hashes[i],
            'role': 'user',
            'created_at': now - (90 - i * 4) * _day,
          });
          ids.add(id);
          await txn.insert('places', {
            'user_id': id,
            'lat': person.lat,
            'lng': person.lng,
            'label': person.place,
            'updated_at': now - 20 * _day,
          });
        }
        ids.add(admin_id);
        final admin_place_row = await txn.query(
          'places',
          columns: ['user_id'],
          where: 'user_id = ?',
          whereArgs: [admin_id],
          limit: 1,
        );
        if (admin_place_row.isEmpty) {
          await txn.insert('places', {
            'user_id': admin_id,
            'lat': 14.7011,
            'lng': 120.9830,
            'label': admin_place,
            'updated_at': now,
          });
        }
        String place_of(int owner) =>
            owner == _admin ? admin_place : _people[owner].place;

        for (final row in rows) {
          row.id = await txn.insert('listings', _listing_map(row, ids[row.owner], now));
        }
        for (final sale in sales) {
          sale.sold.id = await txn.insert(
            'listings', _listing_map(sale.sold, ids[sale.seller], now),
          );
          sale.copy.id = await txn.insert(
            'listings', _listing_map(sale.copy, ids[sale.buyer], now),
          );
          final at = now - sale.sold.days * _day;
          final thread = await _thread(
            txn, sale.sold, ids[sale.seller], ids[sale.buyer], at,
          );
          await _talk(
            txn, thread, ids[sale.buyer], ids[sale.seller],
            _sold_talk(sale.sold, place_of(sale.seller)), at,
          );
          await _order(txn, sale.sold, ids[sale.buyer], 'completed', at);
        }

        for (final entry in pending) {
          final row = _nth(rows, entry.$1, entry.$2);
          final at = now - (5 + entry.$1 % 4) * _hour;
          final thread = await _thread(txn, row, ids[row.owner], ids[entry.$3], at);
          await _talk(txn, thread, ids[entry.$3], ids[row.owner],
              _pending_talk(row, place_of(row.owner)), at);
          await _order(txn, row, ids[entry.$3], 'pending', at);
          await _line(txn, row, ids[entry.$3], 'availed', at, '', 0);
        }
        for (final entry in paid) {
          final row = _nth(rows, entry.$1, entry.$2);
          final at = now - (26 + entry.$1 % 5) * _hour;
          final thread = await _thread(txn, row, ids[row.owner], ids[entry.$3], at);
          await _talk(txn, thread, ids[entry.$3], ids[row.owner],
              _paid_talk(row, place_of(row.owner)), at);
          await _order(txn, row, ids[entry.$3], 'paid', at);
          await _line(txn, row, ids[entry.$3], 'availed', at, '', 0);
        }

        const waiting_notes = [
          'I can pick it up today.',
          'Please consider me, I can pay right away.',
          'Interested. I can meet near the market.',
        ];
        Future<void> queue(_Row row, List<int> buyers, {int turn = -1}) async {
          for (var i = 0; i < buyers.length; i++) {
            final at = now - (4 - i) * _hour;
            final offer = row.price + 50 * (i + 1);
            if (i == turn) {
              await _line(
                txn, row, ids[buyers[i]], 'turn', at,
                'Ready to meet anytime.', row.price,
                turn_at: now - 2 * _hour, turn_until: now + 22 * _hour,
              );
            } else {
              await _line(
                txn, row, ids[buyers[i]], 'waiting', at,
                waiting_notes[i % waiting_notes.length], offer,
              );
            }
          }
        }

        await queue(_nth(rows, 0, 0), [6, 7]);
        await queue(_nth(rows, _admin, 0), [7, 8]);
        await queue(_nth(rows, 5, 0), [2, 3, 9], turn: 0);
        await queue(_nth(rows, _admin, 2), [4, 5, 9], turn: 0);

        final inquiries = <(int, int, int)>[
          (6, 0, 1), (7, 0, 2), (8, 0, _admin), (9, 0, 0),
        ];
        for (final entry in inquiries) {
          final row = _nth(rows, entry.$1, entry.$2);
          final at = now - (2 + entry.$1 % 3) * _hour;
          final thread = await _thread(txn, row, ids[row.owner], ids[entry.$3], at);
          await _talk(txn, thread, ids[entry.$3], ids[row.owner], _inquiry_talk(row), at);
        }
        final swap_row = _nth(rows, _admin, 3, sale: false);
        final swap_at = now - 3 * _hour;
        final swap_thread = await _thread(txn, swap_row, admin_id, ids[3], swap_at);
        await _talk(txn, swap_thread, ids[3], admin_id, _inquiry_talk(swap_row), swap_at);

        for (var owner = 0; owner <= _admin; owner++) {
          final others = rows
              .where((row) => row.owner != owner && row.status == 'active')
              .toList()
            ..shuffle(random);
          for (final row in others.take(3)) {
            await txn.insert(
              'saves',
              {'user_id': ids[owner], 'listing_id': row.id},
              conflictAlgorithm: ConflictAlgorithm.ignore,
            );
          }
        }
      });
    } catch (_) {
      for (final name in created_photos) {
        await PhotoStore.delete(name);
      }
      rethrow;
    }
    step('Done');
    _notify();
    return summary();
  }
}
