import 'dart:io';

import 'package:queue_backend/queue_backend.dart';
import 'package:queue_shared/queue_shared.dart';

const _KEYS = [
  'username',
  'password',
  'first_name',
  'last_name',
  'mobile',
  'address_line',
  'barangay',
  'city',
  'province',
  'postal_code',
];

void main() {
  final input = <String, Object?>{'preferred_contact': 'call'};
  for (final key in _KEYS) {
    var value = Platform.environment['ADMIN_${key.toUpperCase()}'];
    if (value == null) {
      stdout.write('${key.replaceAll('_', ' ')}: ');
      final is_secret = key == 'password' && stdin.hasTerminal;
      if (is_secret) stdin.echoMode = false;
      value = stdin.readLineSync();
      if (is_secret) {
        stdin.echoMode = true;
        stdout.writeln();
      }
    }
    input[key] = value;
  }
  final config = Config.from_environment();
  Directory(config.data_dir).createSync(recursive: true);
  final database = Database.open(config.database_path);
  migrate(database);
  final app = App(database, config);
  try {
    final credentials = validate_fields(CREDENTIAL_FIELDS, input);
    final profile = clean_profile(input);
    database.transaction(() {
      final id = create_user(app,
          role: Role.admin,
          status: 'active',
          username: credentials['username'] as String,
          password: credentials['password'] as String,
          profile: profile);
      app.audit(id, 'create', 'user', id,
          to_status: 'active', details: {'role': 'admin'});
    });
    stdout.writeln('admin created');
  } on ValidationError catch (error) {
    error.fields.forEach((key, value) => stderr.writeln('$key: $value'));
    exitCode = 1;
  } catch (error) {
    stderr.writeln('could not create admin: $error');
    exitCode = 1;
  } finally {
    database.close();
  }
}
