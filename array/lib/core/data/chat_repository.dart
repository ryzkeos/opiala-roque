import 'package:sqflite/sqflite.dart';

import '../errors/app_exception.dart';
import '../storage/photo_store.dart';
import 'line_repository.dart';
import 'listing_repository.dart';
import 'models.dart';
import 'slots.dart';

class ChatRepository {
  ChatRepository(this._db, this._notify);

  final Database _db;
  final void Function() _notify;

  Future<int> ensure_thread({
    required int listing_id,
    required int buyer_id,
  }) async {
    final listing_rows = await _db.query(
      'listings',
      columns: ['seller_id'],
      where: 'id = ?',
      whereArgs: [listing_id],
      limit: 1,
    );
    if (listing_rows.isEmpty) {
      throw const AppException('This listing no longer exists.');
    }
    final seller_id = as_int(listing_rows.first['seller_id']);
    if (seller_id == buyer_id) {
      throw const AppException('You cannot chat with yourself.');
    }
    final existing = await _db.query(
      'threads',
      columns: ['id'],
      where: 'listing_id = ? AND buyer_id = ?',
      whereArgs: [listing_id, buyer_id],
      limit: 1,
    );
    if (existing.isNotEmpty) return as_int(existing.first['id']);
    await _assert_not_reserved_by_other(listing_id, buyer_id);
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await _db.insert('threads', {
      'listing_id': listing_id,
      'buyer_id': buyer_id,
      'seller_id': seller_id,
      'created_at': now,
      'last_message': '',
      'last_at': now,
      'buyer_unread': 0,
      'seller_unread': 0,
    });
    _notify();
    return id;
  }

  Future<void> _assert_not_reserved_by_other(int listing_id, int buyer_id) async {
    final rows = await _db.query(
      'orders',
      columns: ['buyer_id'],
      where: "listing_id = ? AND status IN ('pending', 'paid') AND buyer_id != ?",
      whereArgs: [listing_id, buyer_id],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      throw const AppException(
        'This item is reserved by another buyer. It reopens if that order is cancelled.',
      );
    }
  }

  Future<int> avail({required int listing_id, required int buyer_id}) async {
    final rows = await _db.rawQuery(
      'SELECT denomination, year, series, status, slot_index, series_index, offer, seller_id FROM listings WHERE id = ?',
      [listing_id],
    );
    if (rows.isEmpty) {
      throw const AppException('This listing no longer exists.');
    }
    if (rows.first['status'] != 'active') {
      throw const AppException('This item is no longer available.');
    }
    if (as_int(rows.first['seller_id']) == buyer_id) {
      throw const AppException('You cannot avail your own item.');
    }
    final line_block = await LineRepository.gate(_db, listing_id, buyer_id);
    if (line_block != null) {
      if (line_block != LineRepository.line_block_message) {
        throw AppException(line_block);
      }
      final slot_block = await ListingRepository.avail_block(
        _db,
        buyer_id,
        as_int(rows.first['slot_index']),
        as_text(rows.first['series']),
        as_int(rows.first['year']),
      );
      if (slot_block != null) throw AppException(slot_block);
      await LineRepository.join(_db, listing_id, buyer_id);
      throw const AppException(LineRepository.joined_message);
    }
    final block = await ListingRepository.avail_block(
      _db,
      buyer_id,
      as_int(rows.first['slot_index']),
      as_text(rows.first['series']),
      as_int(rows.first['year']),
    );
    if (block != null) throw AppException(block);
    final swap = rows.first['offer'] == ListingOffer.swap.name;
    final label =
        '${as_text(rows.first['denomination'])} (${as_int(rows.first['year'])})';
    await _assert_not_reserved_by_other(listing_id, buyer_id);
    final thread_id = await ensure_thread(
      listing_id: listing_id,
      buyer_id: buyer_id,
    );
    await _assert_not_reserved_by_other(listing_id, buyer_id);
    final existing = await _db.query(
      'orders',
      where: 'listing_id = ? AND buyer_id = ?',
      whereArgs: [listing_id, buyer_id],
      limit: 1,
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    if (existing.isEmpty) {
      await _db.insert('orders', {
        'listing_id': listing_id,
        'buyer_id': buyer_id,
        'status': OrderStatus.pending.name,
        'created_at': now,
        'updated_at': now,
      });
    } else if (existing.first['status'] == OrderStatus.cancelled.name) {
      await _db.update(
        'orders',
        {'status': OrderStatus.pending.name, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    } else {
      return thread_id;
    }
    await LineRepository.mark_availed(_db, listing_id, buyer_id);
    await _add_message(
      _db,
      thread_id,
      buyer_id,
      swap
          ? 'Hi! I would like to swap for the $label.'
          : 'Hi! I would like to avail the $label.',
      null,
    );
    _notify();
    return thread_id;
  }

  Future<void> _add_message(
    DatabaseExecutor executor,
    int thread_id,
    int sender_id,
    String body,
    String? photo,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await executor.insert('messages', {
      'thread_id': thread_id,
      'sender_id': sender_id,
      'body': body,
      'photo': photo,
      'created_at': now,
    });
    final thread = await executor.query(
      'threads',
      columns: ['buyer_id'],
      where: 'id = ?',
      whereArgs: [thread_id],
      limit: 1,
    );
    final buyer_id = as_int(thread.first['buyer_id']);
    final column = sender_id == buyer_id ? 'seller_unread' : 'buyer_unread';
    await executor.rawUpdate(
      'UPDATE threads SET last_message = ?, last_at = ?, $column = $column + 1 WHERE id = ?',
      [body.isNotEmpty ? body : 'Photo', now, thread_id],
    );
  }

  Future<void> send(
    int thread_id,
    int sender_id, {
    String body = '',
    String? photo,
  }) async {
    final text = body.trim();
    if (text.isEmpty && photo == null) return;
    await _add_message(_db, thread_id, sender_id, text, photo);
    _notify();
  }

  Future<void> mark_read(int thread_id, int user_id) async {
    final changed = await _db.rawUpdate(
      '''
UPDATE threads SET
  buyer_unread = CASE WHEN buyer_id = ? THEN 0 ELSE buyer_unread END,
  seller_unread = CASE WHEN seller_id = ? THEN 0 ELSE seller_unread END
WHERE id = ? AND ((buyer_id = ? AND buyer_unread > 0) OR (seller_id = ? AND seller_unread > 0))
''',
      [user_id, user_id, thread_id, user_id, user_id],
    );
    if (changed > 0) _notify();
  }

  Future<List<ChatMessage>> messages(int thread_id) async {
    final rows = await _db.query(
      'messages',
      where: 'thread_id = ?',
      whereArgs: [thread_id],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(ChatMessage.fromMap).toList();
  }

  Future<ThreadInfo?> thread_info(int thread_id) async {
    final rows = await _db.rawQuery(
      '''
SELECT t.id, t.listing_id, t.buyer_id, t.seller_id,
  l.denomination, l.year, l.series, l.price, l.offer, l.front_photo, l.status AS listing_status,
  ub.full_name AS buyer_name, us.full_name AS seller_name, o.status AS order_status,
  ub.avatar AS buyer_avatar, us.avatar AS seller_avatar
FROM threads t
JOIN listings l ON l.id = t.listing_id
JOIN users ub ON ub.id = t.buyer_id
JOIN users us ON us.id = t.seller_id
LEFT JOIN orders o ON o.listing_id = t.listing_id AND o.buyer_id = t.buyer_id
WHERE t.id = ?
''',
      [thread_id],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return ThreadInfo(
      id: as_int(row['id']),
      listing_id: as_int(row['listing_id']),
      buyer_id: as_int(row['buyer_id']),
      seller_id: as_int(row['seller_id']),
      buyer_name: as_text(row['buyer_name']),
      seller_name: as_text(row['seller_name']),
      label:
          '${as_text(row['denomination'])} - ${as_int(row['year'])} ${as_text(row['series'])}',
      denomination: as_text(row['denomination']),
      price: as_int(row['price']),
      photo: row['front_photo'] as String?,
      listing_status: ListingStatus.values.byName(
        as_text(row['listing_status']),
      ),
      order_status: as_order_status(row['order_status']),
      offer: ListingOffer.values.byName(as_text(row['offer'])),
      buyer_avatar: as_text_or_null(row['buyer_avatar']),
      seller_avatar: as_text_or_null(row['seller_avatar']),
    );
  }

  Future<List<ChatThread>> threads_for(int user_id) async {
    final rows = await _db.rawQuery(
      '''
SELECT t.id, t.listing_id, t.last_message, t.last_at,
  CASE WHEN t.seller_id = ? THEN t.seller_unread ELSE t.buyer_unread END AS unread,
  CASE WHEN t.seller_id = ? THEN 1 ELSE 0 END AS as_seller,
  u.full_name AS other_name, u.avatar AS other_avatar,
  l.denomination, l.year, l.series, l.front_photo, l.status AS listing_status,
  o.status AS order_status
FROM threads t
JOIN listings l ON l.id = t.listing_id
JOIN users u ON u.id = CASE WHEN t.seller_id = ? THEN t.buyer_id ELSE t.seller_id END
LEFT JOIN orders o ON o.listing_id = t.listing_id AND o.buyer_id = t.buyer_id
WHERE t.seller_id = ? OR t.buyer_id = ?
ORDER BY t.last_at DESC
''',
      [user_id, user_id, user_id, user_id, user_id],
    );
    return rows.map((row) {
      final order = as_order_status(row['order_status']);
      final sold =
          row['listing_status'] == ListingStatus.sold.name ||
          order == OrderStatus.completed;
      ChatTag tag = ChatTag.inquiry;
      if (sold) {
        tag = ChatTag.sold;
      } else if (order == OrderStatus.paid) {
        tag = ChatTag.paid;
      } else if (order == OrderStatus.pending) {
        tag = ChatTag.availed;
      }
      return ChatThread(
        id: as_int(row['id']),
        listing_id: as_int(row['listing_id']),
        other_name: as_text(row['other_name']),
        label: '${as_text(row['denomination'])} - ${as_int(row['year'])}',
        denomination: as_text(row['denomination']),
        photo: row['front_photo'] as String?,
        last_message: as_text(row['last_message']),
        last_at: as_int(row['last_at']),
        unread: as_int(row['unread']) > 0,
        tag: tag,
        as_seller: as_int(row['as_seller']) == 1,
        other_avatar: as_text_or_null(row['other_avatar']),
      );
    }).toList();
  }

  Future<int> thread_count(int user_id) async {
    final count = Sqflite.firstIntValue(
      await _db.rawQuery(
        'SELECT COUNT(*) FROM threads WHERE buyer_id = ? OR seller_id = ?',
        [user_id, user_id],
      ),
    );
    return count ?? 0;
  }

  Future<void> mark_paid(int thread_id) async {
    final info = await thread_info(thread_id);
    if (info == null || info.order_status != OrderStatus.pending) {
      throw const AppException('There is no pending order to confirm.');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      await txn.update(
        'orders',
        {'status': OrderStatus.paid.name, 'updated_at': now},
        where: 'listing_id = ? AND buyer_id = ?',
        whereArgs: [info.listing_id, info.buyer_id],
      );
      await _add_message(
        txn,
        thread_id,
        info.seller_id,
        'Payment confirmed.',
        null,
      );
    });
    _notify();
  }

  Future<void> cancel_order(int thread_id, int user_id) async {
    final info = await thread_info(thread_id);
    final order = info?.order_status;
    if (info == null ||
        (order != OrderStatus.pending && order != OrderStatus.paid)) {
      throw const AppException('There is no open order to cancel.');
    }
    final by_seller = user_id == info.seller_id;
    if (!by_seller && user_id != info.buyer_id) {
      throw const AppException('You are not part of this order.');
    }
    if (!by_seller && order == OrderStatus.paid) {
      throw const AppException(
        'The seller already confirmed your payment. Ask the seller to cancel.',
      );
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      await txn.update(
        'orders',
        {'status': OrderStatus.cancelled.name, 'updated_at': now},
        where: 'listing_id = ? AND buyer_id = ?',
        whereArgs: [info.listing_id, info.buyer_id],
      );
      await LineRepository.finish_availed(txn, info.listing_id, info.buyer_id);
      await LineRepository.advance(txn, info.listing_id);
      await _add_message(
        txn,
        thread_id,
        user_id,
        by_seller
            ? 'Order cancelled by the seller. The item is open again.'
            : 'Order cancelled by the buyer. The item is open again.',
        null,
      );
    });
    _notify();
  }

  Future<void> mark_sold(int thread_id) async {
    final info = await thread_info(thread_id);
    if (info == null || info.order_status == null) {
      throw const AppException('The buyer has not availed this item yet.');
    }
    if (info.order_status == OrderStatus.cancelled) {
      throw const AppException('This order was cancelled.');
    }
    final item_rows = await _db.query(
      'listings',
      where: 'id = ?',
      whereArgs: [info.listing_id],
      limit: 1,
    );
    if (item_rows.isEmpty) {
      throw const AppException('This listing no longer exists.');
    }
    final item = item_rows.first;
    if (item['status'] == ListingStatus.sold.name) {
      throw const AppException('This item is already sold.');
    }
    final slot = as_int(item['slot_index']);
    final block = await ListingRepository.avail_block(
      _db,
      info.buyer_id,
      slot,
      as_text(item['series']),
      as_int(item['year']),
    );
    if (block != null) {
      throw AppException(
        'The buyer cannot receive this item. $block Cancel the order instead.',
      );
    }
    final series_index = await ListingRepository.free_cell(
      _db,
      info.buyer_id,
      slot,
    );
    final front = await PhotoStore.copy(item['front_photo'] as String?);
    final back = await PhotoStore.copy(item['back_photo'] as String?);
    final swap = info.offer == ListingOffer.swap;
    final now = DateTime.now().millisecondsSinceEpoch;
    try {
      await _db.transaction((txn) async {
        await txn.update(
          'listings',
          {'status': ListingStatus.sold.name, 'updated_at': now},
          where: 'id = ?',
          whereArgs: [info.listing_id],
        );
        await txn.update(
          'orders',
          {'status': OrderStatus.completed.name, 'updated_at': now},
          where: 'listing_id = ? AND buyer_id = ?',
          whereArgs: [info.listing_id, info.buyer_id],
        );
        await txn.rawUpdate(
          "UPDATE orders SET status = 'cancelled', updated_at = ? WHERE listing_id = ? AND buyer_id != ? AND status IN ('pending', 'paid')",
          [now, info.listing_id, info.buyer_id],
        );
        await LineRepository.advance(txn, info.listing_id);
        await txn.insert('listings', {
          'seller_id': info.buyer_id,
          'denomination': item['denomination'],
          'slot_index': slot,
          'series_index': series_index,
          'year': item['year'],
          'series': item['series'],
          'item_condition': item['item_condition'],
          'price': 0,
          'offer': ListingOffer.sale.name,
          'serial': item['serial'],
          'notes': item['notes'],
          'is_rare': item['is_rare'],
          'status': ListingStatus.collected.name,
          'views': 0,
          'front_photo': front,
          'back_photo': back,
          'created_at': now,
          'updated_at': now,
        });
        await _add_message(
          txn,
          thread_id,
          info.seller_id,
          swap
              ? 'Marked as swapped. It is now in the buyer\'s collection.'
              : 'Marked as sold. It is now in the buyer\'s collection. Thank you!',
          null,
        );
      });
    } catch (_) {
      await PhotoStore.delete(front);
      await PhotoStore.delete(back);
      rethrow;
    }
    _notify();
  }

  Future<List<BuyerEntry>> buyers_for_listing(int listing_id) async {
    final rows = await _db.rawQuery(
      '''
SELECT t.id AS thread_id, u.id AS buyer_id, u.full_name, u.avatar, t.created_at, o.status AS order_status
FROM threads t
JOIN users u ON u.id = t.buyer_id
LEFT JOIN orders o ON o.listing_id = t.listing_id AND o.buyer_id = t.buyer_id
WHERE t.listing_id = ?
ORDER BY t.created_at DESC
''',
      [listing_id],
    );
    return rows
        .map(
          (row) => BuyerEntry(
            thread_id: as_int(row['thread_id']),
            buyer_id: as_int(row['buyer_id']),
            name: as_text(row['full_name']),
            created_at: as_int(row['created_at']),
            order_status: as_order_status(row['order_status']),
            avatar: as_text_or_null(row['avatar']),
          ),
        )
        .toList();
  }

  Future<List<OrderEntry>> purchases_for_buyer(int buyer_id) {
    return _orders(
      person_column: 'l.seller_id',
      where: 'o.buyer_id = ?',
      args: [buyer_id],
    );
  }

  Future<List<OrderEntry>> pending_for_seller(int seller_id) {
    return _orders(
      person_column: 'o.buyer_id',
      where: "l.seller_id = ? AND o.status = 'pending'",
      args: [seller_id],
    );
  }

  Future<List<OrderEntry>> _orders({
    required String person_column,
    required String where,
    required List<Object?> args,
  }) async {
    final rows = await _db.rawQuery('''
SELECT o.id AS order_id, o.listing_id, o.status, o.created_at,
  l.denomination, l.year, l.series, l.price, l.front_photo,
  u.full_name AS person_name, u.avatar AS person_avatar,
  (SELECT t.id FROM threads t WHERE t.listing_id = o.listing_id AND t.buyer_id = o.buyer_id) AS thread_id
FROM orders o
JOIN listings l ON l.id = o.listing_id
JOIN users u ON u.id = $person_column
WHERE $where
ORDER BY o.created_at DESC
''', args);
    return rows
        .map(
          (row) => OrderEntry(
            order_id: as_int(row['order_id']),
            listing_id: as_int(row['listing_id']),
            thread_id: row['thread_id'] == null
                ? null
                : as_int(row['thread_id']),
            label:
                '${as_text(row['denomination'])} - ${as_int(row['year'])} ${as_text(row['series'])}',
            denomination: as_text(row['denomination']),
            price: as_int(row['price']),
            photo: row['front_photo'] as String?,
            status: OrderStatus.values.byName(as_text(row['status'])),
            person_name: as_text(row['person_name']),
            created_at: as_int(row['created_at']),
            person_avatar: as_text_or_null(row['person_avatar']),
          ),
        )
        .toList();
  }
}
