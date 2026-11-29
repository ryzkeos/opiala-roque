typedef Row = Map<String, Object?>;

class SqlError implements Exception {
  SqlError(this.message);
  final String message;
  bool get is_constraint => message.toLowerCase().contains('constraint');
  @override
  String toString() => 'SqlError: $message';
}

abstract class SqlExecutor {
  Future<List<Row>> select(String sql, List<Object?> params);
  Future<int> change(String sql, List<Object?> params);
  Future<int> add(String sql, List<Object?> params);
  Future<void> statement(String sql);
}

abstract class SqlStore implements SqlExecutor {
  Future<T> transaction<T>(Future<T> Function(SqlExecutor executor) body);
}
