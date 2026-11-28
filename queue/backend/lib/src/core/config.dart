import 'dart:io';

class Config {
  Config({
    required this.host,
    required this.port,
    required this.data_dir,
    required this.session_hours,
    required this.trust_proxy,
  });
  final String host;
  final int port;
  final String data_dir;
  final int session_hours;
  final bool trust_proxy;

  String get database_path => '$data_dir/queue.db';
  String get upload_dir => '$data_dir/uploads';
  String get backup_dir => '$data_dir/backups';

  factory Config.from_environment([Map<String, String>? environment]) {
    final env = environment ?? Platform.environment;
    return Config(
      host: env['HOST'] ?? '0.0.0.0',
      port: int.parse(env['PORT'] ?? '8080'),
      data_dir: env['DATA_DIR'] ?? 'data',
      session_hours: int.parse(env['SESSION_HOURS'] ?? '72'),
      trust_proxy: env['TRUST_PROXY'] == 'true',
    );
  }
}
