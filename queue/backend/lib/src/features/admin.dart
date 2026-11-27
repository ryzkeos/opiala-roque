import 'dart:convert';

import 'package:queue_shared/queue_shared.dart';

import '../core/errors.dart';
import '../core/request.dart';
import '../ffi/sqlite.dart';

Object? public_config(Context ctx) {
  final settings = ctx.app.settings();
  return {
    for (final key in ['shop_name', 'privacy_notice', 'queue_open'])
      key: settings[key]
  };
}

Object? get_settings(Context ctx) => ctx.app.settings();

Object? update_settings(Context ctx) {
  final values = validate_fields(SETTING_FIELDS, ctx.body);
  final before = ctx.app.settings();
  final changed = <String, Object?>{};
  for (final entry in values.entries) {
    final value = entry.value ?? '';
    if (before[entry.key] == value) continue;
    changed[entry.key] = {'from': before[entry.key], 'to': value};
    ctx.db.run(
        'INSERT INTO settings (key, value) VALUES (?, ?) '
        'ON CONFLICT(key) DO UPDATE SET value = excluded.value',
        [entry.key, jsonEncode(value)]);
  }
  if (changed.isNotEmpty) {
    ctx.app.audit(ctx.user_id, 'update', 'settings', null, details: changed);
  }
  return ctx.app.settings();
}

Object? dashboard(Context ctx) {
  final db = ctx.db;
  int count_pending(String table) =>
      db.scalar("SELECT COUNT(*) FROM $table WHERE status = 'pending'");
  final today = ctx.app.today();
  final offset = ctx.app.int_setting('timezone_offset_minutes');
  return {
    'service_day': today,
    'pending': {
      'accounts': count_pending('users'),
      'orders': count_pending('orders'),
      'tickets': count_pending('tickets'),
      'visits': count_pending('visits'),
      'payments': count_pending('payments'),
      'remittances': count_pending('remittances'),
    },
    'collected_today_centavos': db.scalar(
        'SELECT COALESCE(SUM(amount_centavos), 0) FROM transactions '
        "WHERE date(created_at, ?) = ?",
        ['$offset minutes', today]),
    'receivable_centavos': db.scalar(
        'SELECT COALESCE(SUM(o.total_centavos - COALESCE((SELECT SUM(t.amount_centavos) '
        'FROM transactions t WHERE t.order_id = o.id), 0)), 0) '
        "FROM orders o WHERE o.status = 'approved'"),
    'cash_with_collectors': db.query(
        "SELECT c.id, c.first_name || ' ' || c.last_name AS collector_name, "
        'SUM(p.amount_centavos) AS amount_centavos FROM payments p '
        'JOIN users c ON c.id = p.collector_id '
        'LEFT JOIN remittances m ON m.id = p.remittance_id '
        "WHERE p.method = 'cash' AND p.status IN ('pending','approved') "
        "AND (m.id IS NULL OR m.status = 'pending') GROUP BY c.id ORDER BY amount_centavos DESC"),
    'tickets_today': db.query(
        'SELECT status, COUNT(*) AS total FROM tickets WHERE service_day = ? GROUP BY status',
        [today]),
    'low_stock_items':
        db.scalar("SELECT COUNT(*) FROM items WHERE status = 'available' "
            'AND quantity_total - quantity_reserved - quantity_sold <= 1'),
  };
}

Object? list_audit(Context ctx) {
  final where = <String>[];
  final params = <Object?>[];
  if (ctx.query['entity'] != null) {
    where.add('a.entity = ?');
    params.add(ctx.query['entity']);
  }
  return paginate(ctx,
      select:
          "a.*, u.first_name || ' ' || u.last_name AS actor_name, u.role AS actor_role",
      from: 'audit_logs a LEFT JOIN users u ON u.id = a.actor_id',
      where: where,
      params: params,
      search_columns: [
        'a.action',
        'a.entity',
        "u.first_name || ' ' || u.last_name"
      ],
      order_by: 'a.id DESC');
}

Object? verify_audit(Context ctx) => ctx.app.verify_audit_chain();

(String, String) _read_range(Context ctx) {
  final from = ctx.query['from'] ?? ctx.app.today();
  final to = ctx.query['to'] ?? from;
  if (!is_valid_date(from) || !is_valid_date(to) || from.compareTo(to) > 0) {
    throw bad_request('Choose a valid date range');
  }
  return (from, to);
}

Object? report_summary(Context ctx) {
  final (from, to) = _read_range(ctx);
  final offset = '${ctx.app.int_setting('timezone_offset_minutes')} minutes';
  const IN_RANGE = 'date(t.created_at, ?) BETWEEN ? AND ?';
  final range = [offset, from, to];
  List<Row> by_status(String table, String date_expression, List<Object?> p) =>
      ctx.db.query(
          'SELECT status, COUNT(*) AS total FROM $table WHERE $date_expression BETWEEN ? AND ? GROUP BY status',
          p);
  return {
    'from': from,
    'to': to,
    'net_collected_centavos': ctx.db.scalar(
        'SELECT COALESCE(SUM(t.amount_centavos), 0) FROM transactions t WHERE $IN_RANGE',
        range),
    'voided_centavos': ctx.db.scalar(
        "SELECT COALESCE(-SUM(t.amount_centavos), 0) FROM transactions t WHERE t.entry_type = 'void' AND $IN_RANGE",
        range),
    'by_method': ctx.db.query(
        'SELECT t.method, SUM(t.amount_centavos) AS amount_centavos FROM transactions t '
        'WHERE $IN_RANGE GROUP BY t.method',
        range),
    'by_collector': ctx.db.query(
        "SELECT c.first_name || ' ' || c.last_name AS collector_name, "
        'SUM(t.amount_centavos) AS amount_centavos, COUNT(*) AS entry_count '
        'FROM transactions t JOIN users c ON c.id = t.collector_id '
        'WHERE $IN_RANGE GROUP BY c.id ORDER BY amount_centavos DESC',
        range),
    'orders': by_status('orders', 'date(created_at, ?)', range),
    'tickets': by_status('tickets', 'service_day', [from, to]),
    'visits': by_status('visits', 'visit_date', [from, to]),
    'queue_times': ctx.db.first(
        'SELECT CAST(ROUND(AVG((julianday(first_called_at) - julianday(reviewed_at)) * 1440)) AS INTEGER) AS average_wait_minutes, '
        'CAST(ROUND(AVG((julianday(finished_at) - julianday(serving_at)) * 1440)) AS INTEGER) AS average_service_minutes '
        "FROM tickets WHERE service_day BETWEEN ? AND ? AND status = 'done'",
        [from, to]),
  };
}

const _EXPORTS = {
  'transactions': (
    'SELECT t.created_at, t.entry_type, t.receipt_number, o.code AS order_code, '
        "b.code AS buyer_code, b.first_name || ' ' || b.last_name AS buyer_name, "
        "c.first_name || ' ' || c.last_name AS collector_name, t.method, "
        't.amount_centavos, t.balance_after_centavos FROM transactions t '
        'JOIN orders o ON o.id = t.order_id JOIN users b ON b.id = t.buyer_id '
        'JOIN users c ON c.id = t.collector_id',
    't.created_at'
  ),
  'payments': (
    'SELECT p.created_at, p.code, p.status, p.receipt_number, o.code AS order_code, '
        "b.first_name || ' ' || b.last_name AS buyer_name, p.method, p.reference_number, "
        'p.amount_centavos, p.paid_at, p.status_reason, p.void_reason FROM payments p '
        'JOIN orders o ON o.id = p.order_id JOIN users b ON b.id = p.buyer_id',
    'p.created_at'
  ),
  'orders': (
    'SELECT o.created_at, o.code, o.status, b.code AS buyer_code, '
        "b.first_name || ' ' || b.last_name AS buyer_name, o.item_sku, o.item_name, "
        'o.item_grade, o.quantity, o.unit_price_centavos, o.total_centavos, '
        'o.released_at, o.received_by_name FROM orders o JOIN users b ON b.id = o.buyer_id',
    'o.created_at'
  ),
};

String _csv_cell(String key, Object? value) {
  var text = value == null ? '' : '$value';
  if (key.endsWith('_centavos') && value is int) {
    final sign = value < 0 ? '-' : '';
    text = '$sign${money_input(value.abs())}';
  } else if (value is String && text.startsWith(RegExp(r'[=+\-@\t\r]'))) {
    text = "'$text";
  }
  return '"${text.replaceAll('"', '""')}"';
}

Object? export_csv(Context ctx) {
  final type = ctx.query['type'] ?? '';
  final export = _EXPORTS[type];
  if (export == null) throw bad_request('Choose a report type');
  final (from, to) = _read_range(ctx);
  final (select, date_column) = export;
  final rows = ctx.db.query(
      '$select WHERE date($date_column, ?) BETWEEN ? AND ? ORDER BY $date_column',
      ['${ctx.app.int_setting('timezone_offset_minutes')} minutes', from, to]);
  final lines = <String>[
    if (rows.isNotEmpty)
      rows.first.keys
          .map((k) => '"${k.replaceAll('_centavos', '')}"')
          .join(','),
    for (final row in rows)
      row.entries.map((e) => _csv_cell(e.key, e.value)).join(','),
  ];
  ctx.app.audit(ctx.user_id, 'export', 'report', null,
      details: {'type': type, 'from': from, 'to': to});
  return Reply.file(utf8.encode('﻿${lines.join('\r\n')}'),
      'text/csv; charset=utf-8', '${type}_${from}_$to.csv');
}

Object? list_notifications(Context ctx) => {
      ...paginate(ctx,
          select: '*',
          from: 'notifications',
          where: ['user_id = ?'],
          params: [ctx.user_id],
          order_by: 'id DESC'),
      'unread': ctx.db.scalar(
          'SELECT COUNT(*) FROM notifications WHERE user_id = ? AND read_at IS NULL',
          [ctx.user_id]),
    };

Object? read_notifications(Context ctx) {
  ctx.db.run(
      'UPDATE notifications SET read_at = ? WHERE user_id = ? AND read_at IS NULL',
      [ctx.app.now(), ctx.user_id]);
  return {'ok': true};
}
