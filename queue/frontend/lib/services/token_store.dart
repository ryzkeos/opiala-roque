import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStore {
  static const _KEY = 'session_token';
  final _storage = const FlutterSecureStorage();

  Future<String?> read() async {
    try {
      return await _storage.read(key: _KEY);
    } catch (_) {
      await _storage.deleteAll();
      return null;
    }
  }

  Future<void> write(String token) => _storage.write(key: _KEY, value: token);
  Future<void> clear() => _storage.delete(key: _KEY);
}
