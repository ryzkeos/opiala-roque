import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class PhotoStore {
  PhotoStore._();

  static Directory? _dir;

  static Future<void> init() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'photos'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _dir = dir;
  }

  static File? file_for(String? name) {
    final dir = _dir;
    if (name == null || name.isEmpty || dir == null) return null;
    return File(p.join(dir.path, name));
  }

  static Future<String> save(String source_path) async {
    final dir = _dir;
    if (dir == null) {
      throw StateError('photo store is not ready');
    }
    final extension = p.extension(source_path);
    final name =
        '${DateTime.now().microsecondsSinceEpoch}${extension.isEmpty ? '.jpg' : extension}';
    await File(source_path).copy(p.join(dir.path, name));
    return name;
  }

  static int _bytes_count = 0;

  static Future<String> save_bytes(
    List<int> bytes, {
    String extension = '.png',
  }) async {
    final dir = _dir;
    if (dir == null) {
      throw StateError('photo store is not ready');
    }
    _bytes_count++;
    final name =
        '${DateTime.now().microsecondsSinceEpoch}_b$_bytes_count$extension';
    await File(p.join(dir.path, name)).writeAsBytes(bytes, flush: true);
    return name;
  }

  static int _copy_count = 0;

  static Future<String?> copy(String? name) async {
    final dir = _dir;
    final source = file_for(name);
    if (dir == null || source == null) return null;
    try {
      if (!await source.exists()) return null;
      final extension = p.extension(source.path);
      _copy_count++;
      final copy_name =
          '${DateTime.now().microsecondsSinceEpoch}_$_copy_count${extension.isEmpty ? '.jpg' : extension}';
      await source.copy(p.join(dir.path, copy_name));
      return copy_name;
    } catch (_) {
      return null;
    }
  }

  static Future<void> delete(String? name) async {
    final file = file_for(name);
    if (file == null) return;
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      return;
    }
  }
}
