import 'dart:io';

import 'package:queue_backend/queue_backend.dart';

Future<void> main() async {
  final config = Config.from_environment();
  Directory(config.data_dir).createSync(recursive: true);
  final database = Database.open(config.database_path);
  migrate(database);
  final app = App(database, config);
  final server =
      await ApiServer(app, build_routes(), before_request: run_maintenance)
          .start();
  stdout.writeln('queue server on http://${config.host}:${server.port}');
  if (database.scalar("SELECT COUNT(*) FROM users WHERE role = 'admin'") == 0) {
    stdout.writeln('no admin yet. run: dart run bin/create_admin.dart');
  }
}
