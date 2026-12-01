class AppException implements Exception {
  const AppException(this.message, {this.code = 'error'});

  final String message;
  final String code;

  bool get is_unauthorized => code == 'unauthorized';

  @override
  String toString() => message;
}
