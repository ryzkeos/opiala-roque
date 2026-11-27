import 'dart:ffi';

import 'native.dart';

const _OK = 0;
const _ROW = 100;
const _DONE = 101;
const _OPEN_READWRITE_CREATE = 0x00000002 | 0x00000004;

final _lib = open_library(
    'SQLITE_PATH', ['libsqlite3.so.0', 'libsqlite3.so', 'libsqlite3.dylib']);

final _open = _lib.lookupFunction<
    Int32 Function(
        Pointer<Uint8>, Pointer<Pointer<Void>>, Int32, Pointer<Void>),
    int Function(Pointer<Uint8>, Pointer<Pointer<Void>>, int,
        Pointer<Void>)>('sqlite3_open_v2');
final _close = _lib.lookupFunction<Int32 Function(Pointer<Void>),
    int Function(Pointer<Void>)>('sqlite3_close_v2');
final _errmsg = _lib.lookupFunction<Pointer<Uint8> Function(Pointer<Void>),
    Pointer<Uint8> Function(Pointer<Void>)>('sqlite3_errmsg');
final _exec = _lib.lookupFunction<
    Int32 Function(Pointer<Void>, Pointer<Uint8>, Pointer<Void>, Pointer<Void>,
        Pointer<Void>),
    int Function(Pointer<Void>, Pointer<Uint8>, Pointer<Void>, Pointer<Void>,
        Pointer<Void>)>('sqlite3_exec');
final _prepare = _lib.lookupFunction<
    Int32 Function(Pointer<Void>, Pointer<Uint8>, Int32, Pointer<Pointer<Void>>,
        Pointer<Void>),
    int Function(Pointer<Void>, Pointer<Uint8>, int, Pointer<Pointer<Void>>,
        Pointer<Void>)>('sqlite3_prepare_v2');
final _step = _lib.lookupFunction<Int32 Function(Pointer<Void>),
    int Function(Pointer<Void>)>('sqlite3_step');
final _finalize = _lib.lookupFunction<Int32 Function(Pointer<Void>),
    int Function(Pointer<Void>)>('sqlite3_finalize');
final _bind_null = _lib.lookupFunction<Int32 Function(Pointer<Void>, Int32),
    int Function(Pointer<Void>, int)>('sqlite3_bind_null');
final _bind_int64 = _lib.lookupFunction<
    Int32 Function(Pointer<Void>, Int32, Int64),
    int Function(Pointer<Void>, int, int)>('sqlite3_bind_int64');
final _bind_double = _lib.lookupFunction<
    Int32 Function(Pointer<Void>, Int32, Double),
    int Function(Pointer<Void>, int, double)>('sqlite3_bind_double');
final _bind_text = _lib.lookupFunction<
    Int32 Function(Pointer<Void>, Int32, Pointer<Uint8>, Int32, IntPtr),
    int Function(
        Pointer<Void>, int, Pointer<Uint8>, int, int)>('sqlite3_bind_text');
final _parameter_count = _lib.lookupFunction<Int32 Function(Pointer<Void>),
    int Function(Pointer<Void>)>('sqlite3_bind_parameter_count');
final _column_count = _lib.lookupFunction<Int32 Function(Pointer<Void>),
    int Function(Pointer<Void>)>('sqlite3_column_count');
final _column_name = _lib.lookupFunction<
    Pointer<Uint8> Function(Pointer<Void>, Int32),
    Pointer<Uint8> Function(Pointer<Void>, int)>('sqlite3_column_name');
final _column_type = _lib.lookupFunction<Int32 Function(Pointer<Void>, Int32),
    int Function(Pointer<Void>, int)>('sqlite3_column_type');
final _column_int64 = _lib.lookupFunction<Int64 Function(Pointer<Void>, Int32),
    int Function(Pointer<Void>, int)>('sqlite3_column_int64');
final _column_double = _lib.lookupFunction<
    Double Function(Pointer<Void>, Int32),
    double Function(Pointer<Void>, int)>('sqlite3_column_double');
final _column_text = _lib.lookupFunction<
    Pointer<Uint8> Function(Pointer<Void>, Int32),
    Pointer<Uint8> Function(Pointer<Void>, int)>('sqlite3_column_text');
final _column_bytes = _lib.lookupFunction<Int32 Function(Pointer<Void>, Int32),
    int Function(Pointer<Void>, int)>('sqlite3_column_bytes');
final _changes = _lib.lookupFunction<Int32 Function(Pointer<Void>),
    int Function(Pointer<Void>)>('sqlite3_changes');
final _last_rowid = _lib.lookupFunction<Int64 Function(Pointer<Void>),
    int Function(Pointer<Void>)>('sqlite3_last_insert_rowid');

typedef Row = Map<String, Object?>;

class SqliteError implements Exception {
  SqliteError(this.message);
  final String message;
  bool get is_constraint => message.contains('constraint');
  @override
  String toString() => 'SqliteError: $message';
}

class Database {
  Database._(this._handle);
  final Pointer<Void> _handle;
  int _depth = 0;

  factory Database.open(String path) => using_arena((arena) {
        final out =
            arena.allocate(sizeOf<Pointer<Void>>()).cast<Pointer<Void>>();
        final code =
            _open(arena.text(path), out, _OPEN_READWRITE_CREATE, nullptr);
        if (code != _OK) throw SqliteError('cannot open database ($code)');
        final database = Database._(out.value);
        database
            .execute_script('PRAGMA foreign_keys=ON; PRAGMA journal_mode=WAL; '
                'PRAGMA busy_timeout=5000; PRAGMA synchronous=FULL;');
        return database;
      });

  SqliteError _error() => SqliteError(read_c_string(_errmsg(_handle)));

  void execute_script(String sql) => using_arena((arena) {
        final code = _exec(_handle, arena.text(sql), nullptr, nullptr, nullptr);
        if (code != _OK) throw _error();
      });

  List<Row> query(String sql, [List<Object?> params = const []]) =>
      using_arena((arena) {
        final out =
            arena.allocate(sizeOf<Pointer<Void>>()).cast<Pointer<Void>>();
        if (_prepare(_handle, arena.text(sql), -1, out, nullptr) != _OK) {
          throw _error();
        }
        final statement = out.value;
        try {
          if (_parameter_count(statement) != params.length) {
            throw SqliteError('parameter count mismatch');
          }
          for (var i = 0; i < params.length; i++) {
            _bind(arena, statement, i + 1, params[i]);
          }
          final rows = <Row>[];
          while (true) {
            final code = _step(statement);
            if (code == _DONE) return rows;
            if (code != _ROW) throw _error();
            rows.add(_read_row(statement));
          }
        } finally {
          _finalize(statement);
        }
      });

  void _bind(Arena arena, Pointer<Void> statement, int index, Object? value) {
    final int code;
    if (value == null) {
      code = _bind_null(statement, index);
    } else if (value is bool) {
      code = _bind_int64(statement, index, value ? 1 : 0);
    } else if (value is int) {
      code = _bind_int64(statement, index, value);
    } else if (value is double) {
      code = _bind_double(statement, index, value);
    } else if (value is String) {
      final pointer = arena.text(value);
      var length = 0;
      while (pointer[length] != 0) {
        length++;
      }
      code = _bind_text(statement, index, pointer, length, -1);
    } else {
      throw SqliteError('unsupported parameter ${value.runtimeType}');
    }
    if (code != _OK) throw _error();
  }

  Row _read_row(Pointer<Void> statement) {
    final row = <String, Object?>{};
    for (var i = 0; i < _column_count(statement); i++) {
      final name = read_c_string(_column_name(statement, i));
      row[name] = switch (_column_type(statement, i)) {
        1 => _column_int64(statement, i),
        2 => _column_double(statement, i),
        5 => null,
        _ => read_c_string(
            _column_text(statement, i), _column_bytes(statement, i)),
      };
    }
    return row;
  }

  Row? first(String sql, [List<Object?> params = const []]) {
    final rows = query(sql, params);
    return rows.isEmpty ? null : rows.first;
  }

  int scalar(String sql, [List<Object?> params = const []]) =>
      (first(sql, params)?.values.first as int?) ?? 0;

  int run(String sql, [List<Object?> params = const []]) {
    query(sql, params);
    return _changes(_handle);
  }

  int insert(String table, Map<String, Object?> values) {
    final columns = values.keys.join(', ');
    final marks = List.filled(values.length, '?').join(', ');
    query('INSERT INTO $table ($columns) VALUES ($marks)',
        values.values.toList());
    return _last_rowid(_handle);
  }

  int update(String table, int id, Map<String, Object?> values) {
    final assignments = values.keys.map((k) => '$k = ?').join(', ');
    return run(
        'UPDATE $table SET $assignments WHERE id = ?', [...values.values, id]);
  }

  T transaction<T>(T Function() body) {
    if (_depth > 0) return body();
    execute_script('BEGIN IMMEDIATE');
    _depth++;
    try {
      final result = body();
      execute_script('COMMIT');
      return result;
    } catch (_) {
      execute_script('ROLLBACK');
      rethrow;
    } finally {
      _depth--;
    }
  }

  void close() => _close(_handle);
}
