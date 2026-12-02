import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../data/slots.dart';
import '../security/password_hasher.dart';

class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const int _version = 7;

  static const String admin_email = 'admin@local.com';
  static const String admin_password = 'admin777';
  static const String admin_name = 'John Ruenz';
  static const String admin_mobile = '09000000000';

  static const String _cell_index =
      "CREATE UNIQUE INDEX idx_listings_cell ON listings(seller_id, slot_index, series_index) WHERE status != 'sold'";

  static const List<String> _schema = [
    '''
CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  full_name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  mobile TEXT NOT NULL,
  salt TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  role TEXT,
  avatar TEXT,
  created_at INTEGER NOT NULL
)
''',
    '''
CREATE TABLE listings (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  seller_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  denomination TEXT NOT NULL,
  slot_index INTEGER NOT NULL,
  series_index INTEGER NOT NULL DEFAULT 0,
  year INTEGER NOT NULL,
  series TEXT NOT NULL,
  item_condition TEXT NOT NULL,
  price INTEGER NOT NULL,
  offer TEXT NOT NULL DEFAULT 'sale',
  serial TEXT NOT NULL DEFAULT '',
  notes TEXT NOT NULL DEFAULT '',
  is_rare INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL,
  views INTEGER NOT NULL DEFAULT 0,
  front_photo TEXT,
  back_photo TEXT,
  is_mock INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)
''',
    '''
CREATE TABLE saves (
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  listing_id INTEGER NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  PRIMARY KEY (user_id, listing_id)
)
''',
    '''
CREATE TABLE threads (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  listing_id INTEGER NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  buyer_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  seller_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at INTEGER NOT NULL,
  last_message TEXT NOT NULL DEFAULT '',
  last_at INTEGER NOT NULL,
  buyer_unread INTEGER NOT NULL DEFAULT 0,
  seller_unread INTEGER NOT NULL DEFAULT 0,
  UNIQUE (listing_id, buyer_id)
)
''',
    '''
CREATE TABLE messages (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  thread_id INTEGER NOT NULL REFERENCES threads(id) ON DELETE CASCADE,
  sender_id INTEGER NOT NULL,
  body TEXT NOT NULL DEFAULT '',
  photo TEXT,
  created_at INTEGER NOT NULL
)
''',
    '''
CREATE TABLE orders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  listing_id INTEGER NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  buyer_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  UNIQUE (listing_id, buyer_id)
)
''',
    'CREATE INDEX idx_listings_slot ON listings(slot_index, status)',
    'CREATE INDEX idx_messages_thread ON messages(thread_id, created_at)',
    _cell_index,
  ];

  static const List<String> _line_schema = [
    '''
CREATE TABLE line_entries (
  seq INTEGER PRIMARY KEY AUTOINCREMENT,
  listing_id INTEGER NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status TEXT NOT NULL,
  joined_at INTEGER NOT NULL,
  turn_at INTEGER,
  turn_until INTEGER,
  updated_at INTEGER NOT NULL,
  message TEXT NOT NULL DEFAULT '',
  offer INTEGER NOT NULL DEFAULT 0
)
''',
    "CREATE UNIQUE INDEX idx_line_live ON line_entries(listing_id, user_id) WHERE status IN ('waiting', 'turn', 'availed')",
    'CREATE INDEX idx_line_listing ON line_entries(listing_id, status, seq)',
    '''
CREATE TABLE sessions (
  token TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at INTEGER NOT NULL,
  last_used_at INTEGER NOT NULL
)
''',
    '''
CREATE TABLE auth_attempts (
  email TEXT PRIMARY KEY,
  fails INTEGER NOT NULL,
  locked_until INTEGER NOT NULL DEFAULT 0
)
''',
  ];

  static const List<String> _place_schema = [
    '''
CREATE TABLE places (
  user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  lat REAL NOT NULL,
  lng REAL NOT NULL,
  label TEXT NOT NULL DEFAULT '',
  updated_at INTEGER NOT NULL
)
''',
  ];

  static Future<AppDatabase> open() async {
    final path = p.join(await getDatabasesPath(), 'peso_collector.db');
    final db = await openDatabase(
      path,
      version: _version,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        for (final statement in _schema) {
          await db.execute(statement);
        }
        for (final statement in _line_schema) {
          await db.execute(statement);
        }
        for (final statement in _place_schema) {
          await db.execute(statement);
        }
      },
      onUpgrade: (db, old_version, new_version) async {
        if (old_version < 2) {
          await _upgrade_to_cells(db);
        }
        if (old_version < 3) {
          for (final statement in _line_schema) {
            await db.execute(statement);
          }
        }
        if (old_version < 4) {
          for (final statement in _place_schema) {
            await db.execute(statement);
          }
        }
        if (old_version < 5) {
          await db.execute(
            'ALTER TABLE users ADD COLUMN avatar TEXT',
          );
        }
        if (old_version < 6) {
          await _add_line_columns(db);
        }
        if (old_version < 7) {
          await _add_mock_column(db);
        }
      },
    );
    await _ensure_admin(db);
    return AppDatabase._(db);
  }

  static Future<void> _add_mock_column(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(listings)');
    final names = columns.map((row) => row['name']).toSet();
    if (!names.contains('is_mock')) {
      await db.execute(
        'ALTER TABLE listings ADD COLUMN is_mock INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  static Future<void> _ensure_admin(Database db) async {
    final rows = await db.query(
      'users',
      columns: ['id', 'role'],
      where: 'email = ?',
      whereArgs: [admin_email],
      limit: 1,
    );
    if (rows.isEmpty) {
      final salt = PasswordHasher.new_salt();
      await db.insert('users', {
        'full_name': admin_name,
        'email': admin_email,
        'mobile': admin_mobile,
        'salt': salt,
        'password_hash': PasswordHasher.hash(admin_password, salt),
        'role': 'admin',
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    } else if (rows.first['role'] != 'admin') {
      await db.update(
        'users',
        {'role': 'admin'},
        where: 'id = ?',
        whereArgs: [rows.first['id']],
      );
    }
  }

  static Future<void> _add_line_columns(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(line_entries)');
    final names = columns.map((row) => row['name']).toSet();
    if (!names.contains('message')) {
      await db.execute(
        "ALTER TABLE line_entries ADD COLUMN message TEXT NOT NULL DEFAULT ''",
      );
    }
    if (!names.contains('offer')) {
      await db.execute(
        'ALTER TABLE line_entries ADD COLUMN offer INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  static Future<void> _upgrade_to_cells(Database db) async {
    await db.execute(
      'ALTER TABLE listings ADD COLUMN series_index INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      "ALTER TABLE listings ADD COLUMN offer TEXT NOT NULL DEFAULT 'sale'",
    );
    await db.execute(
      "UPDATE listings SET status = 'collected', price = 0 WHERE status = 'draft'",
    );
    final rows = await db.query(
      'listings',
      columns: ['id', 'seller_id', 'slot_index', 'series', 'status'],
      orderBy: 'id ASC',
    );
    final taken = <String>{};
    for (final row in rows) {
      final id = row['id'] as int;
      if (row['status'] == 'sold') continue;
      final owner = row['seller_id'] as int;
      final slot = row['slot_index'] as int;
      if (slot < 0 || slot >= Slots.all.length) {
        await db.update(
          'listings',
          {'status': 'sold'},
          where: 'id = ?',
          whereArgs: [id],
        );
        continue;
      }
      final count = Slots.all[slot].cell_count;
      var cell = Slots.series_match(slot, (row['series'] as String?) ?? '');
      if (cell < 0 || taken.contains('$owner:$slot:$cell')) {
        cell = -1;
        for (var i = 0; i < count; i++) {
          if (!taken.contains('$owner:$slot:$i')) {
            cell = i;
            break;
          }
        }
      }
      if (cell < 0) {
        await db.update(
          'listings',
          {'status': 'sold'},
          where: 'id = ?',
          whereArgs: [id],
        );
        continue;
      }
      taken.add('$owner:$slot:$cell');
      await db.update(
        'listings',
        {'series_index': cell},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await db.execute(_cell_index);
  }
}
