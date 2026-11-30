import 'dart:convert';

import 'package:queue_shared/queue_shared.dart';

import 'security.dart';
import 'database.dart';
import 'config.dart';
import 'errors.dart';

const DEFAULT_SETTINGS = <String, Object?>{
  'shop_name': 'Money Collector Queue',
  'shop_address': '',
  'shop_contact': '',
  'queue_open': true,
  'daily_ticket_limit': 100,
  'priority_per_regular': 2,
  'average_service_minutes': 10,
  'max_calls_before_no_show': 3,
  'order_hold_days': 7,
  'timezone_offset_minutes': 480,
  'privacy_notice':
      'We collect your name, contact details and address to process orders, '
      'queue numbers, visits and payments. Only authorized staff can see '
      'them. You may ask the shop to view or correct your details.',
};

class App {
  App(this.db, this.config, {DateTime Function()? clock})
    : clock = clock ?? (() => DateTime.now().toUtc());
  final Database db;
  final Config config;
  final DateTime Function() clock;

  String now() => clock().toUtc().toIso8601String();

  Future<Map<String, Object?>> settings() async {
    final result = {...DEFAULT_SETTINGS};
    for (final row in await db.query('SELECT key, value FROM settings')) {
      result[row['key'] as String] = jsonDecode(row['value'] as String);
    }
    return result;
  }

  Future<int> int_setting(String key) async => (await settings())[key] as int;

  Future<String> today() async =>
      service_day(clock(), await int_setting('timezone_offset_minutes'));

  Future<int> next_sequence(String name) async {
    await db.run('INSERT OR IGNORE INTO counters (name, value) VALUES (?, 0)', [
      name,
    ]);
    await db.run('UPDATE counters SET value = value + 1 WHERE name = ?', [
      name,
    ]);
    return await db.scalar('SELECT value FROM counters WHERE name = ?', [name]);
  }

  String make_code(String prefix, int id) =>
      '$prefix-${id.toString().padLeft(6, '0')}';

  Future<Row> require_row(String table, int id) async {
    final row = await db.first('SELECT * FROM $table WHERE id = ?', [id]);
    if (row == null) throw not_found();
    return row;
  }

  static String _audit_hash(String previous, List<Object?> parts) =>
      sha256_hex(jsonEncode([previous, ...parts]));

  Future<void> audit(
    int? actor_id,
    String action,
    String entity,
    int? entity_id, {
    String? from_status,
    String? to_status,
    Map<String, Object?>? details,
  }) async {
    final previous =
        (await db.first(
              'SELECT entry_hash FROM audit_logs ORDER BY id DESC LIMIT 1',
            ))?['entry_hash']
            as String? ??
        '';
    final created_at = now();
    final encoded = details == null ? null : jsonEncode(details);
    await db.insert('audit_logs', {
      'actor_id': actor_id,
      'action': action,
      'entity': entity,
      'entity_id': entity_id,
      'from_status': from_status,
      'to_status': to_status,
      'details': encoded,
      'created_at': created_at,
      'previous_hash': previous,
      'entry_hash': _audit_hash(previous, [
        actor_id,
        action,
        entity,
        entity_id,
        from_status,
        to_status,
        encoded,
        created_at,
      ]),
    });
  }

  Future<Map<String, Object?>> verify_audit_chain() async {
    var previous = '';
    var checked = 0;
    var last_id = 0;
    while (true) {
      final rows = await db.query(
        'SELECT * FROM audit_logs WHERE id > ? ORDER BY id LIMIT 500',
        [last_id],
      );
      if (rows.isEmpty) return {'is_valid': true, 'checked': checked};
      for (final row in rows) {
        final expected = _audit_hash(previous, [
          row['actor_id'],
          row['action'],
          row['entity'],
          row['entity_id'],
          row['from_status'],
          row['to_status'],
          row['details'],
          row['created_at'],
        ]);
        if (row['previous_hash'] != previous || row['entry_hash'] != expected) {
          return {
            'is_valid': false,
            'checked': checked,
            'broken_at': row['id'],
          };
        }
        previous = row['entry_hash'] as String;
        last_id = row['id'] as int;
        checked++;
      }
    }
  }

  Future<List<Row>> history(
    String entity,
    int entity_id,
  ) async => await db.query(
    'SELECT a.action, a.from_status, a.to_status, a.details, a.created_at, '
    "u.first_name || ' ' || u.last_name AS actor_name, u.role AS actor_role "
    'FROM audit_logs a LEFT JOIN users u ON u.id = a.actor_id '
    'WHERE a.entity = ? AND a.entity_id = ? ORDER BY a.id',
    [entity, entity_id],
  );

  Future<void> notify(
    int user_id,
    String title,
    String body, [
    String? entity,
    int? entity_id,
  ]) async {
    await db.insert('notifications', {
      'user_id': user_id,
      'title': title,
      'body': body,
      'entity': entity,
      'entity_id': entity_id,
      'created_at': now(),
    });
  }

  Future<void> notify_admins(
    String title,
    String body, [
    String? entity,
    int? entity_id,
  ]) async {
    for (final admin in await db.query(
      "SELECT id FROM users WHERE role = 'admin' AND status = 'active'",
    )) {
      await notify(admin['id'] as int, title, body, entity, entity_id);
    }
  }
}
