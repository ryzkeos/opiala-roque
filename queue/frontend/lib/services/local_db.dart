import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:queue_shared/queue_shared.dart';
import 'package:sqflite/sqflite.dart';

class OutboxRecord extends OutboxEntry {
  const OutboxRecord({
    required super.id,
    required super.idempotency_key,
    required super.path,
    required super.body,
    required super.summary,
    super.last_error,
    required this.created_at,
  });
  final String created_at;
}

class LocalDb implements OutboxStore {
  LocalDb._(this._db);
  final Database _db;

  static Future<LocalDb> open() async {
    final database = await openDatabase(
      path.join(await getDatabasesPath(), 'queue_local.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE cache (key TEXT PRIMARY KEY, body TEXT NOT NULL, saved_at TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE outbox (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'owner_id INTEGER NOT NULL, idempotency_key TEXT NOT NULL UNIQUE, '
          'path TEXT NOT NULL, body TEXT NOT NULL, summary TEXT NOT NULL, '
          'last_error TEXT, created_at TEXT NOT NULL)',
        );
      },
    );
    return LocalDb._(database);
  }

  Future<String?> read_setting(String key) async {
    final rows = await _db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> write_setting(String key, String value) => _db.insert(
    'settings',
    {'key': key, 'value': value},
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  Future<void> save_cache(String key, String body) => _db.insert('cache', {
    'key': key,
    'body': body,
    'saved_at': DateTime.now().toUtc().toIso8601String(),
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<(Map<String, Object?>, String)?> read_cache(String key) async {
    final rows = await _db.query('cache', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    final body = jsonDecode(rows.first['body'] as String) as Map;
    return (body.cast<String, Object?>(), rows.first['saved_at'] as String);
  }

  Future<void> clear_cache() => _db.delete('cache');

  Future<int> add_to_outbox(
    int owner_id,
    String idempotency_key,
    String target,
    Map<String, Object?> body,
    String summary,
  ) => _db.insert('outbox', {
    'owner_id': owner_id,
    'idempotency_key': idempotency_key,
    'path': target,
    'body': jsonEncode(body),
    'summary': summary,
    'created_at': DateTime.now().toUtc().toIso8601String(),
  });

  @override
  Future<List<OutboxRecord>> pending(int user_id) async {
    final rows = await _db.query(
      'outbox',
      where: 'owner_id = ?',
      whereArgs: [user_id],
      orderBy: 'id',
    );
    return [
      for (final row in rows)
        OutboxRecord(
          id: row['id'] as int,
          idempotency_key: row['idempotency_key'] as String,
          path: row['path'] as String,
          body: (jsonDecode(row['body'] as String) as Map)
              .cast<String, Object?>(),
          summary: row['summary'] as String,
          last_error: row['last_error'] as String?,
          created_at: row['created_at'] as String,
        ),
    ];
  }

  Future<int> outbox_size() async =>
      Sqflite.firstIntValue(
        await _db.rawQuery('SELECT COUNT(*) FROM outbox'),
      ) ??
      0;

  @override
  Future<void> remove(int id) =>
      _db.delete('outbox', where: 'id = ?', whereArgs: [id]);

  @override
  Future<void> mark_failed(int id, String message) => _db.update(
    'outbox',
    {'last_error': message},
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<void> retry(int id) => _db.update(
    'outbox',
    {'last_error': null},
    where: 'id = ?',
    whereArgs: [id],
  );
}
