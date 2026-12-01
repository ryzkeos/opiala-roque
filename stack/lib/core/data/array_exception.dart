class ArrayException implements Exception {
  const ArrayException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => message;
}
