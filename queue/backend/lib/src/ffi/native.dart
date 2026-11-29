import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

typedef _MallocC = Pointer<Void> Function(IntPtr size);
typedef _MallocDart = Pointer<Void> Function(int size);
typedef _FreeC = Void Function(Pointer<Void> pointer);
typedef _FreeDart = void Function(Pointer<Void> pointer);

final _libc = DynamicLibrary.process();
final _malloc = _libc.lookupFunction<_MallocC, _MallocDart>('malloc');
final _free = _libc.lookupFunction<_FreeC, _FreeDart>('free');

class Arena {
  final _allocations = <Pointer<Void>>[];

  Pointer<Void> allocate(int size) {
    final pointer = _malloc(size < 1 ? 1 : size);
    if (pointer == nullptr) throw StateError('out of memory');
    _allocations.add(pointer);
    return pointer;
  }

  Pointer<Uint8> bytes(List<int> data) {
    final pointer = allocate(data.length + 1).cast<Uint8>();
    final view = pointer.asTypedList(data.length + 1);
    view.setAll(0, data);
    view[data.length] = 0;
    return pointer;
  }

  Pointer<Uint8> text(String value) => bytes(utf8.encode(value));

  void release() {
    for (final pointer in _allocations) {
      _free(pointer);
    }
    _allocations.clear();
  }
}

T using_arena<T>(T Function(Arena arena) body) {
  final arena = Arena();
  try {
    return body(arena);
  } finally {
    arena.release();
  }
}

String read_c_string(Pointer<Uint8> pointer, [int? length]) {
  if (pointer == nullptr) return '';
  var size = length ?? 0;
  if (length == null) {
    while (pointer[size] != 0) {
      size++;
    }
  }
  return utf8.decode(pointer.asTypedList(size), allowMalformed: true);
}

DynamicLibrary open_library(String env_key, List<String> candidates) {
  final override = Platform.environment[env_key];
  for (final name in [if (override != null) override, ...candidates]) {
    try {
      return DynamicLibrary.open(name);
    } on ArgumentError {
      continue;
    }
  }
  throw StateError('Library not found. Set $env_key to its full path.');
}
