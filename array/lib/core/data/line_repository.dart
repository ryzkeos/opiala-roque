import 'package:sqflite/sqflite.dart';

import 'models.dart';

class LineSummary {
  const LineSummary({
    required this.length,
    required this.front_name,
    required this.front_status,
  });

  final int length;
  final String? front_name;
  final LineStatus? front_status;
}

class LineRepository {
  LineRepository(this._db);

  final Database _db;

  static const int turn_hours = 24;

  static const String line_block_message =
      'Someone is ahead of you in line. Join the line in Peso Queue.';

  static const String joined_message =
      'You are in line for this item. Follow your turn in Peso Queue.';

  static const String rejected_message =
      'The seller did not approve your turn. Try again after 24 hours.';

  static Future<void> advance(DatabaseExecutor db, int listing_id) async {
    if (db is Database) {
      await db.transaction((txn) => _advance(txn, listing_id));
    } else {
      await _advance(db, listing_id);
    }
  }

  static Future<void> _advance(DatabaseExecutor db, int listing_id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.rawUpdate(
      "UPDATE line_entries SET status = 'expired', updated_at = ? WHERE listing_id = ? AND status = 'turn' AND turn_until < ?",
      [now, listing_id, now],
    );
    final item = await db.query(
      'listings',
      columns: ['status'],
      where: 'id = ?',
      whereArgs: [listing_id],
      limit: 1,
    );
    if (item.isEmpty || item.first['status'] != ListingStatus.active.name) {
      await db.rawUpdate(
        "UPDATE line_entries SET status = 'closed', updated_at = ? WHERE listing_id = ? AND status IN ('waiting', 'turn')",
        [now, listing_id],
      );
      await db.rawUpdate(
        "UPDATE line_entries SET status = 'done', updated_at = ? WHERE listing_id = ? AND status = 'availed'",
        [now, listing_id],
      );
      return;
    }
    final turn = await db.query(
      'line_entries',
      columns: ['seq'],
      where: "listing_id = ? AND status = 'turn'",
      whereArgs: [listing_id],
      limit: 1,
    );
    if (turn.isNotEmpty) return;
    final open_order = await db.query(
      'orders',
      columns: ['id'],
      where: "listing_id = ? AND status IN ('pending', 'paid')",
      whereArgs: [listing_id],
      limit: 1,
    );
    if (open_order.isNotEmpty) return;
    final next = await db.query(
      'line_entries',
      columns: ['seq'],
      where: "listing_id = ? AND status = 'waiting'",
      whereArgs: [listing_id],
      orderBy: 'seq ASC',
      limit: 1,
    );
    if (next.isEmpty) return;
    await db.update(
      'line_entries',
      {
        'status': LineStatus.turn.name,
        'turn_at': now,
        'turn_until': now + turn_hours * 3600 * 1000,
        'updated_at': now,
      },
      where: 'seq = ?',
      whereArgs: [next.first['seq']],
    );
  }

  static Future<String?> gate(
    DatabaseExecutor db,
    int listing_id,
    int user_id,
  ) async {
    await advance(db, listing_id);
    final since =
        DateTime.now().millisecondsSinceEpoch - turn_hours * 3600 * 1000;
    final rejected = await db.query(
      'line_entries',
      columns: ['seq'],
      where:
          "listing_id = ? AND user_id = ? AND status = 'rejected' AND updated_at > ?",
      whereArgs: [listing_id, user_id, since],
      limit: 1,
    );
    if (rejected.isNotEmpty) return rejected_message;
    final live = await db.query(
      'line_entries',
      where: "listing_id = ? AND status IN ('waiting', 'turn')",
      whereArgs: [listing_id],
    );
    if (live.isEmpty) return null;
    final mine = await db.query(
      'line_entries',
      columns: ['status'],
      where: "listing_id = ? AND user_id = ? AND status IN ('turn', 'availed')",
      whereArgs: [listing_id, user_id],
      limit: 1,
    );
    if (mine.isNotEmpty) return null;
    return line_block_message;
  }

  static Future<void> join(
    DatabaseExecutor db,
    int listing_id,
    int user_id,
  ) async {
    final live = await db.query(
      'line_entries',
      columns: ['seq'],
      where:
          "listing_id = ? AND user_id = ? AND status IN ('waiting', 'turn', 'availed')",
      whereArgs: [listing_id, user_id],
      limit: 1,
    );
    if (live.isEmpty) {
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.insert('line_entries', {
        'listing_id': listing_id,
        'user_id': user_id,
        'status': LineStatus.waiting.name,
        'joined_at': now,
        'updated_at': now,
      });
    }
    await advance(db, listing_id);
  }

  static Future<void> mark_availed(
    DatabaseExecutor db,
    int listing_id,
    int user_id,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final changed = await db.rawUpdate(
      "UPDATE line_entries SET status = 'availed', updated_at = ? WHERE listing_id = ? AND user_id = ? AND status = 'turn'",
      [now, listing_id, user_id],
    );
    if (changed > 0) return;
    final live = await db.query(
      'line_entries',
      columns: ['seq'],
      where:
          "listing_id = ? AND user_id = ? AND status IN ('waiting', 'turn', 'availed')",
      whereArgs: [listing_id, user_id],
      limit: 1,
    );
    if (live.isNotEmpty) return;
    await db.insert('line_entries', {
      'listing_id': listing_id,
      'user_id': user_id,
      'status': LineStatus.availed.name,
      'joined_at': now,
      'updated_at': now,
    });
  }

  static Future<void> finish_availed(
    DatabaseExecutor db,
    int listing_id,
    int user_id,
  ) async {
    await db.rawUpdate(
      "UPDATE line_entries SET status = 'done', updated_at = ? WHERE listing_id = ? AND user_id = ? AND status = 'availed'",
      [DateTime.now().millisecondsSinceEpoch, listing_id, user_id],
    );
  }

  Future<LineSummary> summary(int listing_id) async {
    await advance(_db, listing_id);
    final rows = await _db.rawQuery(
      "SELECT e.status, u.full_name FROM line_entries e JOIN users u ON u.id = e.user_id WHERE e.listing_id = ? AND e.status IN ('waiting', 'turn') ORDER BY e.seq ASC",
      [listing_id],
    );
    if (rows.isEmpty) {
      return const LineSummary(length: 0, front_name: null, front_status: null);
    }
    return LineSummary(
      length: rows.length,
      front_name: as_text(rows.first['full_name']),
      front_status: LineStatus.values.byName(as_text(rows.first['status'])),
    );
  }
}
