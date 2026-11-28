import 'dart:convert';
import 'dart:ffi';
import 'dart:math';

import 'native.dart';

final _lib = open_library(
    'CRYPTO_PATH', ['libcrypto.so.3', 'libcrypto.so', 'libcrypto.dylib']);

final _evp_sha256 =
    _lib.lookupFunction<Pointer<Void> Function(), Pointer<Void> Function()>(
        'EVP_sha256');
final _pbkdf2 = _lib.lookupFunction<
    Int32 Function(Pointer<Uint8>, Int32, Pointer<Uint8>, Int32, Int32,
        Pointer<Void>, Int32, Pointer<Uint8>),
    int Function(Pointer<Uint8>, int, Pointer<Uint8>, int, int, Pointer<Void>,
        int, Pointer<Uint8>)>('PKCS5_PBKDF2_HMAC');
final _sha256 = _lib.lookupFunction<
    Pointer<Uint8> Function(Pointer<Uint8>, IntPtr, Pointer<Uint8>),
    Pointer<Uint8> Function(Pointer<Uint8>, int, Pointer<Uint8>)>('SHA256');

const PASSWORD_ITERATIONS = 600000;
final _random = Random.secure();

List<int> random_bytes(int length) =>
    List<int>.generate(length, (_) => _random.nextInt(256));

String to_hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

String sha256_hex(String value) => using_arena((arena) {
      final data = utf8.encode(value);
      final out = arena.allocate(32).cast<Uint8>();
      _sha256(arena.bytes(data), data.length, out);
      return to_hex(out.asTypedList(32));
    });

String _derive(String password, List<int> salt, int iterations) =>
    using_arena((arena) {
      final secret = utf8.encode(password);
      final out = arena.allocate(32).cast<Uint8>();
      final code = _pbkdf2(arena.bytes(secret), secret.length,
          arena.bytes(salt), salt.length, iterations, _evp_sha256(), 32, out);
      if (code != 1) throw StateError('password hashing failed');
      return to_hex(out.asTypedList(32));
    });

String hash_password(String password) {
  final salt = random_bytes(16);
  final digest = _derive(password, salt, PASSWORD_ITERATIONS);
  return 'pbkdf2_sha256\$$PASSWORD_ITERATIONS\$${base64.encode(salt)}\$$digest';
}

bool verify_password(String password, String stored) {
  final parts = stored.split('\$');
  if (parts.length != 4) return false;
  final digest =
      _derive(password, base64.decode(parts[2]), int.parse(parts[1]));
  return constant_time_equals(digest, parts[3]);
}

bool constant_time_equals(String a, String b) {
  if (a.length != b.length) return false;
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return difference == 0;
}
