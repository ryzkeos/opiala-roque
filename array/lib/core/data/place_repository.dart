import 'package:sqflite/sqflite.dart';

import '../errors/app_exception.dart';

class MyPlace {
  const MyPlace({required this.lat, required this.lng, required this.label});

  final double lat;
  final double lng;
  final String label;
}

class PlaceRepository {
  PlaceRepository(this._db, this._changed);

  final Database _db;
  final void Function() _changed;

  Future<MyPlace?> mine(int user_id) async {
    final rows = await _db.query(
      'places',
      where: 'user_id = ?',
      whereArgs: [user_id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return MyPlace(
      lat: (row['lat'] as num).toDouble(),
      lng: (row['lng'] as num).toDouble(),
      label: '${row['label'] ?? ''}',
    );
  }

  Future<void> save(
    int user_id, {
    required double lat,
    required double lng,
    required String label,
  }) async {
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      throw const AppException('That location is not on the map.');
    }
    final clean = label.trim();
    await _db.insert('places', {
      'user_id': user_id,
      'lat': lat,
      'lng': lng,
      'label': clean.length > 60 ? clean.substring(0, 60) : clean,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    _changed();
  }

  Future<void> clear(int user_id) async {
    await _db.delete('places', where: 'user_id = ?', whereArgs: [user_id]);
    _changed();
  }
}
