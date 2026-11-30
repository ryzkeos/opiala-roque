import 'package:sqflite/sqflite.dart' as sqflite;

import 'sql_store.dart';

class _SqfliteExecutor implements SqlExecutor {
  _SqfliteExecutor(this._target);
  final sqflite.DatabaseExecutor _target;

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on sqflite.DatabaseException catch (error) {
      throw SqlError('$error');
    }
  }

  @override
  Future<List<Row>> select(String sql, List<Object?> params) =>
      _run(() => _target.rawQuery(sql, params));

  @override
  Future<int> change(String sql, List<Object?> params) =>
      _run(() => _target.rawUpdate(sql, params));

  @override
  Future<int> add(String sql, List<Object?> params) =>
      _run(() => _target.rawInsert(sql, params));

  @override
  Future<void> statement(String sql) => _run(() => _target.execute(sql));
}

class SqfliteStore extends _SqfliteExecutor implements SqlStore {
  SqfliteStore._(this._database) : super(_database);
  final sqflite.Database _database;

  static Future<SqfliteStore> open(String path) async => SqfliteStore._(
    await sqflite.openDatabase(
      path,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
    ),
  );

  @override
  Future<T> transaction<T>(Future<T> Function(SqlExecutor executor) body) =>
      _run(
        () => _database.transaction((inner) => body(_SqfliteExecutor(inner))),
      );
}
