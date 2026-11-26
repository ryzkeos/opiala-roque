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
      'role': null,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    final created = await by_id(id);
    return created!;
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

  Future<void> set_role(int id, UserRole role) async {
    await _db.update(
      'users',
      {'role': role.name},
      where: 'id = ?',
      whereArgs: [id],
    );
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
}
