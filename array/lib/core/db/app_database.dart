import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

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
  created_at INTEGER NOT NULL
)
''',
    '''
CREATE TABLE listings (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  seller_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  denomination TEXT NOT NULL,
  slot_index INTEGER NOT NULL,
  year INTEGER NOT NULL,
  series TEXT NOT NULL,
  item_condition TEXT NOT NULL,
  price INTEGER NOT NULL,
  serial TEXT NOT NULL DEFAULT '',
  notes TEXT NOT NULL DEFAULT '',
  is_rare INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL,
  views INTEGER NOT NULL DEFAULT 0,
  front_photo TEXT,
  back_photo TEXT,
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
  ];

  static Future<AppDatabase> open() async {
    final path = p.join(await getDatabasesPath(), 'peso_collector.db');
    final db = await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        for (final statement in _schema) {
          await db.execute(statement);
        }
      },
    );
    return AppDatabase._(db);
  }
}
