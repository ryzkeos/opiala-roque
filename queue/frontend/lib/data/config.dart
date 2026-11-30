class Config {
  const Config({required this.data_dir, this.session_hours = 72});
  final String data_dir;
  final int session_hours;

  String get upload_dir => '$data_dir/uploads';
}
