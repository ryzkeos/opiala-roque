import 'sql_store.dart';

export 'sql_store.dart' show Row, SqlError;

class Database {
  Database(this._store);
  final SqlStore _store;
  SqlExecutor? _active;

  SqlExecutor get _executor => _active ?? _store;

  List<Object?> _bind(List<Object?> params) => [
    for (final value in params) value is bool ? (value ? 1 : 0) : value,
  ];

  Future<void> statement(String sql) => _executor.statement(sql);

  Future<List<Row>> query(
    String sql, [
    List<Object?> params = const [],
  ]) async => [
    for (final row in await _executor.select(sql, _bind(params))) {...row},
  ];

  Future<Row?> first(String sql, [List<Object?> params = const []]) async {
    final rows = await query(sql, params);
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> scalar(String sql, [List<Object?> params = const []]) async =>
      ((await first(sql, params))?.values.first as int?) ?? 0;

  Future<int> run(String sql, [List<Object?> params = const []]) =>
      _executor.change(sql, _bind(params));

  Future<int> insert(String table, Map<String, Object?> values) {
    final columns = values.keys.join(', ');
    final marks = List.filled(values.length, '?').join(', ');
    return _executor.add(
      'INSERT INTO $table ($columns) VALUES ($marks)',
      _bind(values.values.toList()),
    );
  }

  Future<int> update(String table, int id, Map<String, Object?> values) {
    final assignments = values.keys.map((k) => '$k = ?').join(', ');
    return run('UPDATE $table SET $assignments WHERE id = ?', [
      ...values.values,
      id,
    ]);
  }

  Future<T> transaction<T>(Future<T> Function() body) {
    if (_active != null) return body();
    return _store.transaction((executor) async {
      _active = executor;
      try {
        return await body();
      } finally {
        _active = null;
      }
    });
  }
}
