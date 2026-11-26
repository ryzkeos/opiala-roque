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
