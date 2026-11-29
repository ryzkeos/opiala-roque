import 'dart:convert';

import 'package:queue_shared/queue_shared.dart';

import 'database.dart';
import 'app_core.dart';
import 'errors.dart';

class Reply {
  Reply.json(Object? data, [this.status = 200])
    : bytes = utf8.encode(jsonEncode(data)),
      content_type = 'application/json; charset=utf-8',
      file_name = null;
  Reply.file(this.bytes, this.content_type, [this.file_name]) : status = 200;
  final int status;
  final List<int> bytes;
  final String content_type;
  final String? file_name;
}

class Context {
  Context(
    this.app, {
    this.user,
    this.params = const {},
    this.query = const {},
    this.body = const {},
    this.raw = const [],
    this.token_hash,
  });
  final App app;
  final Row? user;
  final Map<String, String> params;
  final Map<String, String> query;
  final Map<String, Object?> body;
  final List<int> raw;
  final String? token_hash;

  Database get db => app.db;
  int get user_id => user!['id'] as int;
  Role get role => Role.values.byName(user!['role'] as String);

  int get id {
    final value = int.tryParse(params['id'] ?? '');
    if (value == null) throw not_found();
    return value;
  }

  int? optional_int(String key) {
    final value = body[key];
    if (value == null) return null;
    if (value is! int) throw field_error(key, 'Enter a valid number');
    return value;
  }

  int require_int(String key) {
    final value = optional_int(key);
    if (value == null) throw field_error(key, 'This field is required');
    return value;
  }

  String require_text(String key, String label, [int max_length = 300]) {
    final value = body[key];
    final error = check_field(
      FieldSpec(key, label, required: true, max_length: max_length),
      value,
    );
    if (error != null) throw field_error(key, error);
    return (value as String).trim();
  }
}

Future<Map<String, Object?>> paginate(
  Context ctx, {
  required String select,
  required String from,
  List<String> where = const [],
  List<Object?> params = const [],
  List<String> search_columns = const [],
  required String order_by,
}) async {
  final clauses = [...where];
  final values = [...params];
  final search = ctx.query['search']?.trim() ?? '';
  if (search.isNotEmpty && search_columns.isNotEmpty) {
    final escaped = search
        .replaceAll('\\', '\\\\')
        .replaceAll('%', '\\%')
        .replaceAll('_', '\\_');
    clauses.add(
      '(${search_columns.map((c) => "$c LIKE ? ESCAPE '\\'").join(' OR ')})',
    );
    values.addAll(List.filled(search_columns.length, '%$escaped%'));
  }
  final filter = clauses.isEmpty ? '' : ' WHERE ${clauses.join(' AND ')}';
  final page = (int.tryParse(ctx.query['page'] ?? '') ?? 1).clamp(1, 100000);
  final page_size = (int.tryParse(ctx.query['page_size'] ?? '') ?? 20).clamp(
    1,
    100,
  );
  return {
    'total': await ctx.db.scalar('SELECT COUNT(*) FROM $from$filter', values),
    'page': page,
    'page_size': page_size,
    'items': await ctx.db.query(
      'SELECT $select FROM $from$filter ORDER BY $order_by LIMIT ? OFFSET ?',
      [...values, page_size, (page - 1) * page_size],
    ),
  };
}

Transition require_transition(
  Context ctx,
  List<Transition> flow,
  String action,
  String status,
) {
  final transition = find_transition(flow, action);
  if (transition == null) throw not_found('Unknown action');
  if (!transition.roles.contains(ctx.role)) throw forbidden();
  final expected = ctx.body['expected_status'];
  if ((expected != null && expected != status) ||
      !transition.from.contains(status)) {
    throw conflict(
      'This record is now ${label_of(status)}. Refresh and try again',
    );
  }
  return transition;
}

String? read_reason(Context ctx, Transition transition) {
  if (transition.needs_reason) return ctx.require_text('reason', 'Reason');
  final value = ctx.body['reason'];
  if (value == null || value is! String || value.trim().isEmpty) return null;
  return ctx.require_text('reason', 'Reason');
}
