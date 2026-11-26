import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class PasswordHasher {
  PasswordHasher._();

  static const int _rounds = 20000;

  static String new_salt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  static String hash(String password, String salt) {
    final salt_bytes = utf8.encode(salt);
    List<int> digest = sha256.convert(utf8.encode('$salt:$password')).bytes;
    for (var i = 0; i < _rounds; i++) {
      digest = sha256.convert([...digest, ...salt_bytes]).bytes;
    }
    return base64Url.encode(digest);
  }

  static bool verify(String password, String salt, String expected) {
    return hash(password, salt) == expected;
  }
}
