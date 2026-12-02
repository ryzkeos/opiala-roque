import 'package:sqflite/sqflite.dart';

import '../errors/app_exception.dart';
import '../security/password_hasher.dart';
import 'models.dart';

class UserRepository {
  UserRepository(this._db);

  final Database _db;

  Future<AppUser?> by_id(int id) async {
    final rows = await _db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<AppUser> create({
    required String full_name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final clean_email = email.trim().toLowerCase();
    final existing = await _db.query(
      'users',
      columns: ['id'],
      where: 'email = ?',
      whereArgs: [clean_email],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw const AppException('An account with this email already exists.');
    }
    final salt = PasswordHasher.new_salt();
    final id = await _db.insert('users', {
      'full_name': full_name.trim(),
      'email': clean_email,
      'mobile': mobile.trim(),
      'salt': salt,
      'password_hash': PasswordHasher.hash(password, salt),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    final created = await by_id(id);
    return created!;
  }

  Future<AppUser> set_avatar(int id, String? avatar) async {
    await _db.update(
      'users',
      {'avatar': avatar},
      where: 'id = ?',
      whereArgs: [id],
    );
    final updated = await by_id(id);
    return updated!;
  }

  Future<AppUser> sign_in(String email, String password) async {
    final rows = await _db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppException('Wrong email or password.');
    }
    final row = rows.first;
    final ok = PasswordHasher.verify(
      password,
      as_text(row['salt']),
      as_text(row['password_hash']),
    );
    if (!ok) {
      throw const AppException('Wrong email or password.');
    }
    return AppUser.fromMap(row);
  }

  Future<void> update_profile(
    int id, {
    required String full_name,
    required String mobile,
  }) async {
    await _db.update(
      'users',
      {'full_name': full_name.trim(), 'mobile': mobile.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> reset_password({
    required String email,
    required String mobile,
    required String new_password,
  }) async {
    final rows = await _db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    final given = _digits(mobile);
    if (rows.isEmpty || _digits(as_text(rows.first['mobile'])) != given) {
      throw const AppException('Email and mobile number do not match.');
    }
    await _store_password(as_int(rows.first['id']), new_password);
  }

  Future<void> change_password(
    int id, {
    required String current_password,
    required String new_password,
  }) async {
    final rows = await _db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AppException('Account not found.');
    }
    final ok = PasswordHasher.verify(
      current_password,
      as_text(rows.first['salt']),
      as_text(rows.first['password_hash']),
    );
    if (!ok) {
      throw const AppException('Current password is incorrect.');
    }
    await _store_password(id, new_password);
  }

  Future<void> _store_password(int id, String password) async {
    final salt = PasswordHasher.new_salt();
    await _db.update(
      'users',
      {'salt': salt, 'password_hash': PasswordHasher.hash(password, salt)},
      where: 'id = ?',
      whereArgs: [id],
    );
    await _db.delete('sessions', where: 'user_id = ?', whereArgs: [id]);
  }

  String _digits(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
  }
}
