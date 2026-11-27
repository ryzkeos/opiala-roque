import 'dart:io';

import 'package:queue_backend/queue_backend.dart';

void main() {
  final config = Config.from_environment();
  if (!File(config.database_path).existsSync()) {
    stderr.writeln('no database found at ${config.database_path}');
    exitCode = 1;
    return;
  }
  Directory(config.backup_dir).createSync(recursive: true);
  final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(':', '-');
  final target = '${config.backup_dir}/queue_$stamp.db';
  final database = Database.open(config.database_path);
  database.query('VACUUM INTO ?', [target]);
  database.close();
  stdout.writeln('backup saved to $target');
  stdout.writeln('copy ${config.upload_dir} too, it holds the photos');
}
