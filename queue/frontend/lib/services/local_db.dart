import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart' show getDatabasesPath;

import '../data/app_core.dart';
import '../data/config.dart';
import '../data/database.dart';
import '../data/engine.dart';
import '../data/routes.dart';
import '../data/schema.dart';
import '../data/sqflite_store.dart';

class LocalDb {
  LocalDb._(this._store, this.engine);
  final SqfliteStore _store;
  final LocalEngine engine;

  static Future<LocalDb> open() async {
    final root = await getDatabasesPath();
    final store = await SqfliteStore.open(path.join(root, 'queue.db'));
    final database = Database(store);
    await migrate(database);
    final engine = LocalEngine(
      App(database, Config(data_dir: path.join(root, 'queue_files'))),
      build_routes(),
      before_request: run_maintenance,
      on_error: (error, stack) =>
          debugPrint('request failed: ${error.runtimeType}\n$stack'),
    );
    return LocalDb._(store, engine);
  }

  Future<String?> read_setting(String key) async {
    final rows = await _store.select(
      'SELECT value FROM preferences WHERE key = ?',
      [key],
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> write_setting(String key, String value) => _store.change(
    'INSERT OR REPLACE INTO preferences (key, value) VALUES (?, ?)',
    [key, value],
  );
}
