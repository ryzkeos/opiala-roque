import 'dart:math';

import '../errors/app_exception.dart';
import 'array_client.dart';
import 'models.dart';

class _FakeUser {
  _FakeUser(this.id, this.full_name, this.email, this.mobile, this.password);

  final int id;
  final String full_name;
  final String email;
  final String mobile;
  final String password;
}

class _FakeItem {
  _FakeItem({
    required this.id,
    required this.owner_id,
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
  });

  final int id;
  final int owner_id;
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
  String status = 'active';
}

class _FakeRow {
  _FakeRow({
    required this.seq,
    required this.item_id,
    required this.user_id,
    required this.status,
    required this.joined_at,
  });

  final int seq;
  final int item_id;
  final int user_id;
  EntryStatus status;
  final int joined_at;
  int? turn_at;
  int? turn_until;
}

class _FakeSession {
  _FakeSession(this.user_id, this.last_used_at);

  final int user_id;
  int last_used_at;
}

class _Attempt {
  int fails = 0;
  int locked_until = 0;
}

class FakeArrayClient implements ArrayClient {
  FakeArrayClient({int Function()? now, bool seeded = true})
    : _clock = now ?? (() => DateTime.now().millisecondsSinceEpoch) {
    if (seeded) _seed();
  }

  static const int turn_hours = 24;
  static const int turn_millis = turn_hours * 3600 * 1000;
  static const int session_millis = 30 * 24 * 3600 * 1000;
  static const int max_fails = 5;
  static const int lock_millis = 60 * 1000;
  static const String demo_email = 'juan@mail.com';
  static const String demo_password = 'password123';

  final int Function() _clock;
  final Map<int, _FakeUser> _users = {};
  final Map<int, _FakeItem> _items = {};
  final Map<String, _FakeSession> _sessions = {};
  final Map<String, _Attempt> _attempts = {};
  final List<_FakeRow> _rows = [];
  final Set<int> _pending_orders = {};
  final Random _random = Random(7);
  int _next_user = 1;
  int _next_item = 1;
  int _next_seq = 1;
  int array_opened = 0;
  bool installed = true;
  int version = 1;

  int _now() => _clock();

  int add_user({
    required String full_name,
    required String email,
    String mobile = '09170000000',
    String password = 'password123',
  }) {
    final id = _next_user++;
    _users[id] = _FakeUser(id, full_name, email.toLowerCase(), mobile, password);
    return id;
  }

  int add_item({
    required int owner_id,
    required String denomination,
    required int slot_index,
    required String series,
    required int year,
    String condition = 'Uncirculated',
    int price = 100,
    String offer = 'sale',
    String serial = '',
    String notes = '',
    bool is_rare = false,
  }) {
    final id = _next_item++;
    _items[id] = _FakeItem(
      id: id,
      owner_id: owner_id,
      denomination: denomination,
      slot_index: slot_index,
      series: series,
      year: year,
      condition: condition,
      price: offer == 'swap' ? 0 : price,
      offer: offer,
      serial: serial,
      notes: notes,
      is_rare: is_rare,
    );
    return id;
  }

  void set_item_status(int item_id, String status) {
    _items[item_id]!.status = status;
    _advance(item_id);
  }

  void hold_order(int item_id) => _pending_orders.add(item_id);

  void release_order(int item_id) {
    _pending_orders.remove(item_id);
    _advance(item_id);
  }

  void mark_availed(int item_id, int user_id) {
    for (final row in _rows) {
      if (row.item_id == item_id &&
          row.user_id == user_id &&
          row.status == EntryStatus.turn) {
        row.status = EntryStatus.availed;
      }
    }
  }

  void _seed() {
    final maria = add_user(full_name: 'Maria Santos', email: 'maria@mail.com');
    final ramon = add_user(full_name: 'Ramon Reyes', email: 'ramon@mail.com');
    final liza = add_user(full_name: 'Liza Cruz', email: 'liza@mail.com');
    add_user(
      full_name: 'Juan Dela Cruz',
      email: demo_email,
      mobile: '09171234567',
      password: demo_password,
    );
    add_item(owner_id: maria, denomination: 'PHP 500', slot_index: 1, series: 'New Design', year: 1987, condition: 'Uncirculated', price: 4500, is_rare: true, notes: 'Clean corners, no folds.');
    add_item(owner_id: maria, denomination: 'PHP 100', slot_index: 3, series: 'BSP', year: 2010, condition: 'Fine', price: 250);
    add_item(owner_id: maria, denomination: '1 Peso', slot_index: 9, series: 'Pilipinas', year: 1983, condition: 'Very Fine', offer: 'swap', notes: 'Swap for a 5 peso coin.');
    add_item(owner_id: ramon, denomination: 'PHP 1000', slot_index: 0, series: 'New Generation', year: 2017, condition: 'Uncirculated', price: 1800, serial: 'AB123456');
    add_item(owner_id: ramon, denomination: 'PHP 50', slot_index: 4, series: 'Ang Bagong Lipunan', year: 1981, condition: 'Extremely Fine', price: 600, is_rare: true);
    add_item(owner_id: ramon, denomination: '10 Peso', slot_index: 7, series: 'BSP', year: 2001, condition: 'Fine', price: 40);
    add_item(owner_id: liza, denomination: 'PHP 20', slot_index: 5, series: 'New Design', year: 1998, condition: 'Good', price: 90);
    add_item(owner_id: liza, denomination: 'PHP 200', slot_index: 2, series: 'New Generation', year: 2012, condition: 'Uncirculated', price: 520);
    add_item(owner_id: liza, denomination: '5 Peso', slot_index: 8, series: 'Pilipinas', year: 1995, condition: 'Fine', price: 35);
    add_item(owner_id: liza, denomination: 'PHP 100', slot_index: 10, series: 'Centennial', year: 1998, condition: 'Uncirculated', price: 900, is_rare: true, notes: 'Independence centennial issue.');
    add_item(owner_id: ramon, denomination: 'PHP 500', slot_index: 11, series: 'Error Note', year: 2019, condition: 'Very Fine', price: 3000, is_rare: true, notes: 'Misaligned print.');
    add_item(owner_id: maria, denomination: '20 Peso', slot_index: 6, series: 'BSP', year: 2019, condition: 'Uncirculated', price: 60);
  }

  AppException _error(String code, String message) {
    return AppException(message, code: code);
  }

  AppUser _user_model(_FakeUser user) {
    return AppUser(
      id: user.id,
      full_name: user.full_name,
      email: user.email,
      mobile: user.mobile,
    );
  }

  String _new_token(int user_id) {
    final bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    final token = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    _sessions[token] = _FakeSession(user_id, _now());
    return token;
  }

  int _authorize(String token) {
    final session = _sessions[token];
    if (token.isEmpty || session == null) {
      throw _error('unauthorized', 'Sign in again.');
    }
    final stamp = _now();
    if (stamp - session.last_used_at > session_millis) {
      _sessions.remove(token);
      throw _error('unauthorized', 'Sign in again.');
    }
    session.last_used_at = stamp;
    return session.user_id;
  }

  @override
  Future<bool> is_installed() async => installed;

  @override
  Future<bool> open_array() async {
    array_opened++;
    return installed;
  }

  @override
  Future<int> ping() async => version;

  @override
  Future<Session> sign_up({
    required String full_name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final name = full_name.trim();
    final mail = email.trim().toLowerCase();
    final phone = mobile.trim();
    if (name.isEmpty) throw _error('bad_request', 'Enter your full name.');
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail)) {
      throw _error('bad_request', 'Enter a valid email address.');
    }
    if (phone.replaceAll(RegExp(r'\D'), '').length < 10) {
      throw _error('bad_request', 'Enter a valid mobile number.');
    }
    if (password.length < 8) {
      throw _error('bad_request', 'Use a password with at least 8 characters.');
    }
    if (_users.values.any((user) => user.email == mail)) {
      throw _error('conflict', 'An account with this email already exists.');
    }
    final id = add_user(
      full_name: name,
      email: mail,
      mobile: phone,
      password: password,
    );
    return Session(token: _new_token(id), user: _user_model(_users[id]!));
  }

  @override
  Future<Session> sign_in({
    required String email,
    required String password,
  }) async {
    final mail = email.trim().toLowerCase();
    if (mail.isEmpty || password.isEmpty) {
      throw _error('bad_request', 'Enter your email and password.');
    }
    final stamp = _now();
    final attempt = _attempts.putIfAbsent(mail, _Attempt.new);
    if (attempt.locked_until > stamp) {
      throw _locked(attempt.locked_until - stamp);
    }
    final found = _users.values.where((user) => user.email == mail);
    final user = found.isEmpty ? null : found.first;
    if (user == null || user.password != password) {
      attempt.fails++;
      if (attempt.fails >= max_fails) {
        attempt.fails = 0;
        attempt.locked_until = stamp + lock_millis;
        throw _locked(lock_millis);
      }
      throw _error('unauthorized', 'Wrong email or password.');
    }
    _attempts.remove(mail);
    return Session(token: _new_token(user.id), user: _user_model(user));
  }

  AppException _locked(int remaining) {
    final seconds = (remaining + 999) ~/ 1000;
    return _error('locked', 'Too many tries. Try again in $seconds seconds.');
  }

  @override
  Future<void> sign_out(String token) async {
    _sessions.remove(token);
  }

  @override
  Future<AppUser> me(String token) async {
    final id = _authorize(token);
    return _user_model(_users[id]!);
  }

  int _line_length(int item_id) {
    return _rows
        .where((row) => row.item_id == item_id && row.status.is_live)
        .length;
  }

  Item _item_model(_FakeItem item) {
    return Item(
      id: item.id,
      owner_id: item.owner_id,
      owner_name: _users[item.owner_id]!.full_name,
      denomination: item.denomination,
      slot_index: item.slot_index,
      series: item.series,
      year: item.year,
      condition: item.condition,
      price: item.offer == 'swap' ? 0 : item.price,
      offer: item.offer,
      serial: item.serial,
      notes: item.notes,
      is_rare: item.is_rare,
      line_length: _line_length(item.id),
      has_front_photo: false,
      has_back_photo: false,
    );
  }

  Entry _entry_model(_FakeRow row) {
    return Entry(
      id: row.seq,
      item_id: row.item_id,
      status: row.status,
      joined_at: row.joined_at,
      turn_at: row.turn_at,
      turn_until: row.turn_until,
    );
  }

  int _position_of(_FakeRow target) {
    return _rows
        .where(
          (row) =>
              row.item_id == target.item_id &&
              row.status.is_live &&
              row.seq <= target.seq,
        )
        .length;
  }

  LineInfo _line_info(int item_id, int user_id) {
    _FakeRow? mine;
    for (final row in _rows) {
      if (row.item_id == item_id &&
          row.user_id == user_id &&
          (row.status.is_live || row.status == EntryStatus.availed)) {
        mine = row;
        break;
      }
    }
    return LineInfo(
      length: _line_length(item_id),
      my_entry: mine == null ? null : _entry_model(mine),
      position: mine == null || mine.status == EntryStatus.availed
          ? null
          : _position_of(mine),
      turn_hours: turn_hours,
    );
  }

  void _advance(int item_id) {
    final stamp = _now();
    final item_rows = _rows.where((row) => row.item_id == item_id).toList();
    for (final row in item_rows) {
      if (row.status == EntryStatus.turn &&
          row.turn_until != null &&
          row.turn_until! < stamp) {
        row.status = EntryStatus.expired;
      }
    }
    final item = _items[item_id];
    if (item == null || item.status != 'active') {
      for (final row in item_rows) {
        if (row.status == EntryStatus.waiting ||
            row.status == EntryStatus.turn) {
          row.status = EntryStatus.closed;
        } else if (row.status == EntryStatus.availed) {
          row.status = EntryStatus.done;
        }
      }
      return;
    }
    if (item_rows.any((row) => row.status == EntryStatus.turn)) return;
    if (_pending_orders.contains(item_id)) return;
    final waiting = item_rows
        .where((row) => row.status == EntryStatus.waiting)
        .toList()
      ..sort((a, b) => a.seq.compareTo(b.seq));
    if (waiting.isEmpty) return;
    final next = waiting.first;
    next.status = EntryStatus.turn;
    next.turn_at = stamp;
    next.turn_until = stamp + turn_millis;
  }

  void _advance_all() {
    for (final id in _items.keys.toList()) {
      _advance(id);
    }
  }

  @override
  Future<List<Item>> list_items(
    String token, {
    String query = '',
    int? slot_index,
    int limit = 30,
    int offset = 0,
  }) async {
    final user_id = _authorize(token);
    _advance_all();
    final max = limit.clamp(1, 100).toInt();
    final skip = offset < 0 ? 0 : offset;
    final needle = query.trim().toLowerCase();
    final matches = _items.values.where((item) {
      if (item.status != 'active' || item.owner_id == user_id) return false;
      if (slot_index != null && item.slot_index != slot_index) return false;
      if (needle.isEmpty) return true;
      return item.denomination.toLowerCase().contains(needle) ||
          item.series.toLowerCase().contains(needle) ||
          item.year.toString().contains(needle) ||
          item.notes.toLowerCase().contains(needle);
    }).toList()
      ..sort((a, b) => b.id.compareTo(a.id));
    return matches.skip(skip).take(max).map(_item_model).toList();
  }

  @override
  Future<ItemDetail> get_item(String token, int item_id) async {
    final user_id = _authorize(token);
    _advance(item_id);
    final item = _items[item_id];
    if (item == null) throw _error('not_found', 'That item was not found.');
    if (item.status != 'active') {
      throw _error('item_unavailable', 'This item is no longer available.');
    }
    return ItemDetail(
      item: _item_model(item),
      line: _line_info(item_id, user_id),
    );
  }

  String? _avail_block(int user_id, _FakeItem item) {
    final owns_same = _items.values.any(
      (other) =>
          other.owner_id == user_id &&
          other.slot_index == item.slot_index &&
          other.series.toLowerCase() == item.series.toLowerCase() &&
          other.year == item.year &&
          other.status != 'sold',
    );
    if (owns_same) {
      return 'You already own this series and year, so you cannot avail it.';
    }
    if (item.slot_index < 0 || item.slot_index >= Slots.cells.length) {
      return null;
    }
    final taken = _items.values
        .where(
          (other) =>
              other.owner_id == user_id &&
              other.slot_index == item.slot_index &&
              other.status != 'sold',
        )
        .length;
    if (taken >= Slots.cells[item.slot_index]) {
      return 'Your ${Slots.titles[item.slot_index]} slot is full. Make room first.';
    }
    return null;
  }

  @override
  Future<LineInfo> join_line(String token, int item_id) async {
    final user_id = _authorize(token);
    _advance(item_id);
    final item = _items[item_id];
    if (item == null) throw _error('not_found', 'That item was not found.');
    if (item.status != 'active') {
      throw _error('item_unavailable', 'This item is no longer available.');
    }
    if (item.owner_id == user_id) {
      throw _error('own_item', 'This is your own item.');
    }
    final live = _rows.any(
      (row) =>
          row.item_id == item_id &&
          row.user_id == user_id &&
          (row.status.is_live || row.status == EntryStatus.availed),
    );
    if (live) {
      throw _error('already_in_line', 'You are already in line for this item.');
    }
    final block = _avail_block(user_id, item);
    if (block != null) throw _error('item_unavailable', block);
    _rows.add(
      _FakeRow(
        seq: _next_seq++,
        item_id: item_id,
        user_id: user_id,
        status: EntryStatus.waiting,
        joined_at: _now(),
      ),
    );
    _advance(item_id);
    return _line_info(item_id, user_id);
  }

  @override
  Future<LineInfo> leave_line(String token, int item_id) async {
    final user_id = _authorize(token);
    _FakeRow? mine;
    for (final row in _rows) {
      if (row.item_id == item_id &&
          row.user_id == user_id &&
          row.status.is_live) {
        mine = row;
        break;
      }
    }
    if (mine == null) {
      throw _error('not_in_line', 'You are not in line for this item.');
    }
    mine.status = EntryStatus.left;
    _advance(item_id);
    return _line_info(item_id, user_id);
  }

  @override
  Future<List<MyLine>> my_lines(String token) async {
    final user_id = _authorize(token);
    _advance_all();
    final mine = _rows
        .where(
          (row) =>
              row.user_id == user_id &&
              (row.status.is_live || row.status == EntryStatus.availed),
        )
        .toList()
      ..sort((a, b) => a.joined_at.compareTo(b.joined_at));
    final lines = <MyLine>[];
    for (final row in mine) {
      final item = _items[row.item_id];
      if (item == null) continue;
      lines.add(
        MyLine(
          entry: _entry_model(row),
          position: row.status == EntryStatus.availed ? null : _position_of(row),
          item: _item_model(item),
        ),
      );
    }
    return lines;
  }

  @override
  Future<String?> photo_path(String token, int item_id, PhotoSide side) async {
    return null;
  }
}
