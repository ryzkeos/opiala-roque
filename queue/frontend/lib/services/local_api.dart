import 'dart:convert';
import 'dart:typed_data';

import '../data/engine.dart';
import '../data/errors.dart';
import '../data/request.dart';

class AppException implements Exception {
  AppException(this.status, this.code, this.message, [this.fields = const {}]);
  final int status;
  final String code;
  final String message;
  final Map<String, String> fields;
  @override
  String toString() => message;
}

class AppData {
  AppData(this.data);
  final Map<String, Object?> data;
}

class LocalApi {
  LocalApi(this._engine);
  final LocalEngine _engine;
  String? token;
  void Function(String code)? on_session_problem;

  Future<Reply> _call(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, Object?> body = const {},
    List<int>? raw,
  }) async {
    try {
      return await _engine.handle(
        method,
        path,
        query: query,
        body: body,
        raw: raw,
        token: token,
      );
    } on ApiError catch (error) {
      final is_session_problem =
          error.code == 'unauthorized' ||
          error.code == 'password_change_required';
      if (is_session_problem && token != null) {
        on_session_problem?.call(error.code);
      }
      throw AppException(
        error.status,
        error.code,
        error.message,
        error.fields ?? const {},
      );
    }
  }

  Map<String, Object?> _decode(Reply reply) =>
      (jsonDecode(utf8.decode(reply.bytes)) as Map).cast<String, Object?>();

  Future<AppData> get(
    String path, [
    Map<String, String> query = const {},
  ]) async => AppData(_decode(await _call('GET', path, query: query)));

  Future<Map<String, Object?>> post(
    String path, [
    Map<String, Object?> body = const {},
  ]) async => _decode(await _call('POST', path, body: body));

  Future<Map<String, Object?>> put(
    String path,
    Map<String, Object?> body,
  ) async => _decode(await _call('PUT', path, body: body));

  Future<int> upload(List<int> bytes, String purpose) async =>
      _decode(
            await _call(
              'POST',
              '/api/uploads',
              query: {'purpose': purpose},
              raw: bytes,
            ),
          )['id']
          as int;

  Future<Uint8List> photo(int id) async =>
      Uint8List.fromList((await _call('GET', '/api/uploads/$id')).bytes);

  Future<String> download_text(String path, Map<String, String> query) async =>
      utf8.decode((await _call('GET', path, query: query)).bytes);
}
