import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

const PASSWORD_ITERATIONS = 210000;
const _DIGEST_BYTES = 32;
const _BLOCK_BYTES = 64;
const _MASK = 0xffffffff;
const _INITIAL = [
  0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, //
  0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
];
const _ROUND = [
  0x428a2f98,
  0x71374491,
  0xb5c0fbcf,
  0xe9b5dba5,
  0x3956c25b,
  0x59f111f1,
  0x923f82a4,
  0xab1c5ed5,
  0xd807aa98,
  0x12835b01,
  0x243185be,
  0x550c7dc3,
  0x72be5d74,
  0x80deb1fe,
  0x9bdc06a7,
  0xc19bf174,
  0xe49b69c1,
  0xefbe4786,
  0x0fc19dc6,
  0x240ca1cc,
  0x2de92c6f,
  0x4a7484aa,
  0x5cb0a9dc,
  0x76f988da,
  0x983e5152,
  0xa831c66d,
  0xb00327c8,
  0xbf597fc7,
  0xc6e00bf3,
  0xd5a79147,
  0x06ca6351,
  0x14292967,
  0x27b70a85,
  0x2e1b2138,
  0x4d2c6dfc,
  0x53380d13,
  0x650a7354,
  0x766a0abb,
  0x81c2c92e,
  0x92722c85,
  0xa2bfe8a1,
  0xa81a664b,
  0xc24b8b70,
  0xc76c51a3,
  0xd192e819,
  0xd6990624,
  0xf40e3585,
  0x106aa070,
  0x19a4c116,
  0x1e376c08,
  0x2748774c,
  0x34b0bcb5,
  0x391c0cb3,
  0x4ed8aa4a,
  0x5b9cca4f,
  0x682e6ff3,
  0x748f82ee,
  0x78a5636f,
  0x84c87814,
  0x8cc70208,
  0x90befffa,
  0xa4506ceb,
  0xbef9a3f7,
  0xc67178f2,
];

final _random = Random.secure();

List<int> random_bytes(int length) =>
    List<int>.generate(length, (_) => _random.nextInt(256));

String to_hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

int _rotate(int value, int bits) =>
    ((value >> bits) | (value << (32 - bits))) & _MASK;

void _compress(Uint32List state, Uint32List words) {
  for (var i = 16; i < 64; i++) {
    final x = words[i - 15];
    final y = words[i - 2];
    final low = _rotate(x, 7) ^ _rotate(x, 18) ^ (x >> 3);
    final high = _rotate(y, 17) ^ _rotate(y, 19) ^ (y >> 10);
    words[i] = words[i - 16] + low + words[i - 7] + high;
  }
  var a = state[0], b = state[1], c = state[2], d = state[3];
  var e = state[4], f = state[5], g = state[6], h = state[7];
  for (var i = 0; i < 64; i++) {
    final upper = _rotate(e, 6) ^ _rotate(e, 11) ^ _rotate(e, 25);
    final choice = (e & f) ^ ((e ^ _MASK) & g);
    final first = (h + upper + choice + _ROUND[i] + words[i]) & _MASK;
    final lower = _rotate(a, 2) ^ _rotate(a, 13) ^ _rotate(a, 22);
    final majority = (a & b) ^ (a & c) ^ (b & c);
    h = g;
    g = f;
    f = e;
    e = (d + first) & _MASK;
    d = c;
    c = b;
    b = a;
    a = (first + lower + majority) & _MASK;
  }
  state[0] += a;
  state[1] += b;
  state[2] += c;
  state[3] += d;
  state[4] += e;
  state[5] += f;
  state[6] += g;
  state[7] += h;
}

Uint8List _finish(Uint32List start, List<int> data, int prefix_bytes) {
  final total = prefix_bytes + data.length;
  final padded_length = ((data.length + 8) ~/ _BLOCK_BYTES + 1) * _BLOCK_BYTES;
  final padded = Uint8List(padded_length)..setAll(0, data);
  padded[data.length] = 0x80;
  final view = ByteData.sublistView(padded)
    ..setUint32(padded_length - 8, (total * 8) >> 32)
    ..setUint32(padded_length - 4, (total * 8) & _MASK);
  final state = Uint32List.fromList(start);
  final words = Uint32List(64);
  for (var offset = 0; offset < padded_length; offset += _BLOCK_BYTES) {
    for (var i = 0; i < 16; i++) {
      words[i] = view.getUint32(offset + i * 4);
    }
    _compress(state, words);
  }
  final out = ByteData(_DIGEST_BYTES);
  for (var i = 0; i < 8; i++) {
    out.setUint32(i * 4, state[i]);
  }
  return out.buffer.asUint8List();
}

Uint8List sha256_bytes(List<int> data) =>
    _finish(Uint32List.fromList(_INITIAL), data, 0);

String sha256_hex(String value) => to_hex(sha256_bytes(utf8.encode(value)));

Uint32List _keyed_state(List<int> key, int pad) {
  final words = Uint32List(64);
  final block = Uint8List(_BLOCK_BYTES)..setAll(0, key);
  for (var i = 0; i < _BLOCK_BYTES; i++) {
    block[i] ^= pad;
  }
  final view = ByteData.sublistView(block);
  for (var i = 0; i < 16; i++) {
    words[i] = view.getUint32(i * 4);
  }
  final state = Uint32List.fromList(_INITIAL);
  _compress(state, words);
  return state;
}

Uint8List pbkdf2_sha256(List<int> secret, List<int> salt, int iterations) {
  final key = secret.length > _BLOCK_BYTES ? sha256_bytes(secret) : secret;
  final inner = _keyed_state(key, 0x36);
  final outer = _keyed_state(key, 0x5c);
  Uint8List sign(List<int> data) =>
      _finish(outer, _finish(inner, data, _BLOCK_BYTES), _BLOCK_BYTES);

  var block = sign([...salt, 0, 0, 0, 1]);
  final result = Uint8List.fromList(block);
  final state = Uint32List(8);
  final words = Uint32List(64);
  final current = Uint32List(8);
  final total = Uint32List(8);
  final first_view = ByteData.sublistView(block);
  for (var i = 0; i < 8; i++) {
    current[i] = first_view.getUint32(i * 4);
    total[i] = current[i];
  }
  void step(Uint32List start) {
    words.setRange(0, 8, current);
    words[8] = 0x80000000;
    words.fillRange(9, 15, 0);
    words[15] = (_BLOCK_BYTES + _DIGEST_BYTES) * 8;
    state.setAll(0, start);
    _compress(state, words);
    current.setAll(0, state);
  }

  for (var round = 1; round < iterations; round++) {
    step(inner);
    step(outer);
    for (var i = 0; i < 8; i++) {
      total[i] ^= current[i];
    }
  }
  final out = ByteData.sublistView(result);
  for (var i = 0; i < 8; i++) {
    out.setUint32(i * 4, total[i]);
  }
  return result;
}

String _derive(String password, List<int> salt, int iterations) =>
    to_hex(pbkdf2_sha256(utf8.encode(password), salt, iterations));

Future<String> hash_password(String password) {
  final salt = random_bytes(16);
  return Isolate.run(() {
    final digest = _derive(password, salt, PASSWORD_ITERATIONS);
    return 'pbkdf2_sha256\$$PASSWORD_ITERATIONS\$${base64.encode(salt)}\$$digest';
  });
}

Future<bool> verify_password(String password, String stored) {
  final parts = stored.split('\$');
  if (parts.length != 4) return Future.value(false);
  return Isolate.run(
    () => constant_time_equals(
      _derive(password, base64.decode(parts[2]), int.parse(parts[1])),
      parts[3],
    ),
  );
}

bool constant_time_equals(String a, String b) {
  if (a.length != b.length) return false;
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return difference == 0;
}
