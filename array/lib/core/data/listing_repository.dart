import 'package:sqflite/sqflite.dart';

import '../errors/app_exception.dart';
import '../storage/photo_store.dart';
import 'line_repository.dart';
import 'models.dart';
import 'slots.dart';

class ListingRepository {
  ListingRepository(this._db, this._notify);

  final Database _db;
  final void Function() _notify;

  static const String _select = '''
SELECT l.*, u.full_name AS seller_name, u.avatar AS seller_avatar,
  (SELECT COUNT(*) FROM listings s WHERE s.seller_id = l.seller_id AND s.status = 'sold') AS seller_sales,
  (SELECT COUNT(*) FROM threads t WHERE t.listing_id = l.id) AS buyer_count,
  (SELECT COUNT(*) FROM saves v WHERE v.listing_id = l.id) AS saved_count,
  (SELECT o.buyer_id FROM orders o WHERE o.listing_id = l.id AND o.status IN ('pending', 'paid') ORDER BY o.updated_at DESC LIMIT 1) AS reserved_by
FROM listings l
JOIN users u ON u.id = l.seller_id
''';

  Future<List<Listing>> market({
    required int exclude_seller,
    String query = '',
    String filter = 'All',
    int? slot,
    bool rare_only = false,
    String? condition,
    int? limit,
  }) async {
    final where = <String>["l.status = 'active'", 'l.seller_id != ?'];
    final args = <Object?>[exclude_seller];
    final needle = query.trim();
    if (needle.isNotEmpty) {
      where.add(
        '(l.denomination LIKE ? OR CAST(l.year AS TEXT) LIKE ? OR l.series LIKE ? OR l.serial LIKE ?)',
      );
      for (var i = 0; i < 4; i++) {
        args.add('%$needle%');
      }
    }
    switch (filter) {
      case 'Bills':
        where.add('l.slot_index <= 5');
      case 'Coins':
        where.add('l.slot_index BETWEEN 6 AND 10');
      case 'Rare':
        where.add('l.is_rare = 1');
      case 'Old series':
        where.add('l.year < 2000');
      case 'Swap':
        where.add("l.offer = 'swap'");
    }
    if (slot != null) {
      where.add('l.slot_index = ?');
      args.add(slot);
    }
    if (rare_only) {
      where.add('l.is_rare = 1');
    }
    if (condition != null) {
      where.add('l.item_condition = ?');
      args.add(condition);
    }
    final tail = limit == null ? '' : ' LIMIT $limit';
    final rows = await _db.rawQuery(
      '$_select WHERE ${where.join(' AND ')} ORDER BY l.created_at DESC$tail',
      args,
    );
    return rows.map(Listing.fromMap).toList();
  }

  Future<List<Listing>> by_seller(int seller_id, {int? slot}) async {
    final where = <String>['l.seller_id = ?'];
    final args = <Object?>[seller_id];
    if (slot != null) {
      where.add('l.slot_index = ?');
      args.add(slot);
    }
    final rows = await _db.rawQuery(
      '$_select WHERE ${where.join(' AND ')} ORDER BY l.created_at DESC',
      args,
    );
    return rows.map(Listing.fromMap).toList();
  }

  Future<List<Listing>> active_by_seller(int seller_id) async {
    final rows = await _db.rawQuery(
      "$_select WHERE l.seller_id = ? AND l.status = 'active' ORDER BY l.created_at DESC",
      [seller_id],
    );
    return rows.map(Listing.fromMap).toList();
  }

  Future<Listing?> get(int id) async {
    final rows = await _db.rawQuery('$_select WHERE l.id = ?', [id]);
    if (rows.isEmpty) return null;
    return Listing.fromMap(rows.first);
  }

  Future<Map<int, int>> market_slot_counts(int exclude_seller) async {
    final rows = await _db.rawQuery(
      "SELECT slot_index, COUNT(*) AS c FROM listings WHERE status = 'active' AND seller_id != ? GROUP BY slot_index",
      [exclude_seller],
    );
    return {for (final row in rows) as_int(row['slot_index']): as_int(row['c'])};
  }

  Future<Map<int, Listing>> own_cells(int owner_id) async {
    final rows = await _db.rawQuery(
      "$_select WHERE l.seller_id = ? AND l.status != 'sold' ORDER BY l.created_at ASC",
      [owner_id],
    );
    final result = <int, Listing>{};
    for (final row in rows) {
      final listing = Listing.fromMap(row);
      result[Slots.cell_key(listing.slot_index, listing.series_index)] =
          listing;
    }
    return result;
  }

  static Future<int> free_cell(
    DatabaseExecutor db,
    int owner_id,
    int slot_index,
  ) async {
    final rows = await db.query(
      'listings',
      columns: ['series_index'],
      where: "seller_id = ? AND slot_index = ? AND status != 'sold'",
      whereArgs: [owner_id, slot_index],
    );
    final taken = rows.map((row) => as_int(row['series_index'])).toSet();
    final count = Slots.all[slot_index].cell_count;
    for (var i = 0; i < count; i++) {
      if (!taken.contains(i)) return i;
    }
    return -1;
  }

  static Future<String?> avail_block(
    DatabaseExecutor db,
    int owner_id,
    int slot_index,
    String series,
    int year,
  ) async {
    final dup = await db.query(
      'listings',
      columns: ['id'],
      where:
          "seller_id = ? AND slot_index = ? AND LOWER(series) = LOWER(?) AND year = ? AND status != 'sold'",
      whereArgs: [owner_id, slot_index, series, year],
      limit: 1,
    );
    if (dup.isNotEmpty) {
      return 'You already own this series and year, so you cannot avail it.';
    }
    if (await free_cell(db, owner_id, slot_index) < 0) {
      return 'Your ${Slots.all[slot_index].title} slot is full. Make room first.';
    }
    return null;
  }

  Future<String?> avail_block_for(int user_id, Listing listing) async {
    final line_block = await LineRepository.gate(_db, listing.id, user_id);
    if (line_block != null && line_block != LineRepository.line_block_message) {
      return line_block;
    }
    return avail_block(
      _db,
      user_id,
      listing.slot_index,
      listing.series,
      listing.year,
    );
  }

  Future<void> _assert_cell_free(
    int owner_id,
    int slot_index,
    int series_index,
    String series,
    int year, {
    int? except_id,
  }) async {
    if (!Slots.is_valid_cell(slot_index, series_index)) {
      throw const AppException('That cell does not exist in the array.');
    }
    final rows = await _db.query(
      'listings',
      columns: ['id'],
      where:
          "seller_id = ? AND slot_index = ? AND series_index = ? AND status != 'sold' AND id != ?",
      whereArgs: [owner_id, slot_index, series_index, except_id ?? -1],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      throw const AppException('That cell already holds one of your items.');
    }
    final dup = await _db.query(
      'listings',
      columns: ['id'],
      where:
          "seller_id = ? AND slot_index = ? AND LOWER(series) = LOWER(?) AND year = ? AND status != 'sold' AND id != ?",
      whereArgs: [owner_id, slot_index, series, year, except_id ?? -1],
      limit: 1,
    );
    if (dup.isNotEmpty) {
      throw const AppException(
        'You already have this series and year in this slot.',
      );
    }
  }

  Future<bool> _is_reserved(int id) async {
    final rows = await _db.query(
      'orders',
      columns: ['id'],
      where: "listing_id = ? AND status IN ('pending', 'paid')",
      whereArgs: [id],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> add(int seller_id, ListingInput input) async {
    await _assert_cell_free(
      seller_id,
      input.slot_index,
      input.series_index,
      input.series,
      input.year,
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await _db.insert('listings', {
      'seller_id': seller_id,
      ..._values(input),
      'views': 0,
      'created_at': now,
      'updated_at': now,
    });
    _notify();
    return id;
  }

  Future<void> update(int id, ListingInput input) async {
    final current = await get(id);
    if (current == null) {
      throw const AppException('This listing no longer exists.');
    }
    if (current.is_reserved) {
      throw const AppException(
        'A buyer reserved this item. Cancel the order in chat to edit it.',
      );
    }
    if (current.status == ListingStatus.sold) {
      throw const AppException('This item was already sold.');
    }
    await _assert_cell_free(
      current.seller_id,
      input.slot_index,
      input.series_index,
      input.series,
      input.year,
      except_id: id,
    );
    await _db.update(
      'listings',
      {..._values(input), 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    await LineRepository.advance(_db, id);
    _notify();
  }

  Map<String, Object?> _values(ListingInput input) {
    return {
      'denomination': input.denomination,
      'slot_index': input.slot_index,
      'series_index': input.series_index,
      'year': input.year,
      'series': input.series,
      'item_condition': input.condition,
      'price': input.offer == ListingOffer.swap ? 0 : input.price,
      'offer': input.offer.name,
      'serial': input.serial,
      'notes': input.notes,
      'is_rare': input.is_rare ? 1 : 0,
      'status': input.status.name,
      'front_photo': input.front_photo,
      'back_photo': input.back_photo,
    };
  }

  Future<void> unlist(int id) async {
    if (await _is_reserved(id)) {
      throw const AppException(
        'A buyer reserved this item. Cancel the order in chat first.',
      );
    }
    await _db.update(
      'listings',
      {
        'status': ListingStatus.collected.name,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: "id = ? AND status = 'active'",
      whereArgs: [id],
    );
    await LineRepository.advance(_db, id);
    _notify();
  }

  Future<void> mark_sold(int id) async {
    if (await _is_reserved(id)) {
      throw const AppException(
        'A buyer reserved this item. Finish the sale in chat so it moves to their collection.',
      );
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      await txn.update(
        'listings',
        {'status': ListingStatus.sold.name, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.rawUpdate(
        "UPDATE orders SET status = 'cancelled', updated_at = ? WHERE listing_id = ? AND status = 'pending'",
        [now, id],
      );
    });
    await LineRepository.advance(_db, id);
    _notify();
  }

  Future<void> delete(int id) async {
    final listing = await get(id);
    if (listing == null) return;
    if (await _is_reserved(id)) {
      throw const AppException(
        'A buyer reserved this item. Cancel the order in chat to delete it.',
      );
    }
    await _db.delete('listings', where: 'id = ?', whereArgs: [id]);
    await PhotoStore.delete(listing.front_photo);
    await PhotoStore.delete(listing.back_photo);
    _notify();
  }

  Future<void> add_view(int id, int viewer_id) async {
    await _db.rawUpdate(
      'UPDATE listings SET views = views + 1 WHERE id = ? AND seller_id != ?',
      [id, viewer_id],
    );
  }

  Future<bool> is_saved(int user_id, int listing_id) async {
    final count = Sqflite.firstIntValue(
      await _db.rawQuery(
        'SELECT COUNT(*) FROM saves WHERE user_id = ? AND listing_id = ?',
        [user_id, listing_id],
      ),
    );
    return (count ?? 0) > 0;
  }

  Future<void> toggle_saved(int user_id, int listing_id) async {
    if (await is_saved(user_id, listing_id)) {
      await _db.delete(
        'saves',
        where: 'user_id = ? AND listing_id = ?',
        whereArgs: [user_id, listing_id],
      );
    } else {
      await _db.insert('saves', {
        'user_id': user_id,
        'listing_id': listing_id,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    _notify();
  }

  Future<List<Listing>> saved_listings(int user_id) async {
    final rows = await _db.rawQuery(
      '$_select JOIN saves sv ON sv.listing_id = l.id WHERE sv.user_id = ? ORDER BY l.created_at DESC',
      [user_id],
    );
    return rows.map(Listing.fromMap).toList();
  }

  Future<int> saved_count(int user_id) async {
    final count = Sqflite.firstIntValue(
      await _db.rawQuery('SELECT COUNT(*) FROM saves WHERE user_id = ?', [
        user_id,
      ]),
    );
    return count ?? 0;
  }

  Future<ShopStats> shop_stats(int owner_id) async {
    final collected = Sqflite.firstIntValue(
      await _db.rawQuery(
        "SELECT COUNT(*) FROM listings WHERE seller_id = ? AND status != 'sold'",
        [owner_id],
      ),
    );
    final active = Sqflite.firstIntValue(
      await _db.rawQuery(
        "SELECT COUNT(*) FROM listings WHERE seller_id = ? AND status = 'active'",
        [owner_id],
      ),
    );
    final sold_rows = await _db.rawQuery(
      "SELECT COUNT(*) AS c, COALESCE(SUM(price), 0) AS s FROM listings WHERE seller_id = ? AND status = 'sold'",
      [owner_id],
    );
    final interested = Sqflite.firstIntValue(
      await _db.rawQuery(
        "SELECT COUNT(*) FROM threads t JOIN listings l ON l.id = t.listing_id WHERE l.seller_id = ? AND l.status = 'active'",
        [owner_id],
      ),
    );
    final pending = Sqflite.firstIntValue(
      await _db.rawQuery(
        "SELECT COUNT(*) FROM orders o JOIN listings l ON l.id = o.listing_id WHERE l.seller_id = ? AND o.status = 'pending'",
        [owner_id],
      ),
    );
    return ShopStats(
      collected: collected ?? 0,
      active: active ?? 0,
      sold: as_int(sold_rows.first['c']),
      interested: interested ?? 0,
      sales_total: as_int(sold_rows.first['s']),
      pending_orders: pending ?? 0,
    );
  }

  Future<CollectionCounts> collection_counts(int owner_id) async {
    return CollectionCounts.from_listings(await by_seller(owner_id));
  }

  void require_owner(Listing listing, int user_id) {
    if (listing.seller_id != user_id) {
      throw const AppException('This item belongs to another collector.');
    }
  }
}
