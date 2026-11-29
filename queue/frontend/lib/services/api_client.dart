import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'local_db.dart';

class ApiException implements Exception {
  ApiException(this.status, this.code, this.message, [this.fields = const {}]);
  final int status;
  final String code;
  final String message;
  final Map<String, String> fields;
  bool get is_network => status == 0;
  @override
  String toString() => message;
}

class ApiResult {
  ApiResult(this.data, [this.cached_at]);
  final Map<String, Object?> data;
  final String? cached_at;
}

class ApiClient {
  ApiClient(this.db, this.base_url);
  final LocalDb db;
  final _http = http.Client();
  String base_url;
  String? token;
  int? user_id;
  void Function(String code)? on_session_problem;

  Map<String, String> get auth_headers => {
    if (token != null) 'authorization': 'Bearer $token',
  };

  String upload_url(int id) => '$base_url/api/uploads/$id';

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse(
    '$base_url$path',
  ).replace(queryParameters: query == null || query.isEmpty ? null : query);

  Future<http.Response> _raw(
    String method,
    String path, {
    Map<String, String>? query,
    List<int>? bytes,
    Map<String, String> headers = const {},
  }) async {
    try {
      final request = http.Request(method, _uri(path, query))
        ..headers.addAll({...auth_headers, ...headers});
      if (bytes != null) request.bodyBytes = bytes;
      final response = await http.Response.fromStream(
        await _http.send(request).timeout(REQUEST_TIMEOUT),
      ).timeout(REQUEST_TIMEOUT);
      if (response.statusCode >= 400) throw _read_error(response);
      return response;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        0,
        'timeout',
        'The server took too long. Check your connection',
      );
    } catch (_) {
      throw ApiException(
        0,
        'offline',
        'Cannot reach the server. Check your connection',
      );
    }
  }

  ApiException _read_error(http.Response response) {
    var code = 'server_error';
    var message = 'Something went wrong. Try again';
    var fields = <String, String>{};
    try {
      final error =
          (jsonDecode(utf8.decode(response.bodyBytes)) as Map)['error'] as Map;
      code = error['code'] as String;
      message = error['message'] as String;
      fields = ((error['fields'] as Map?) ?? {}).cast<String, String>();
    } catch (_) {
      code = 'server_error';
    }
    final is_session_problem =
        (response.statusCode == 401 && code == 'unauthorized') ||
        code == 'password_change_required';
    if (is_session_problem && token != null) on_session_problem?.call(code);
    return ApiException(response.statusCode, code, message, fields);
  }

  Map<String, Object?> _decode(http.Response response) {
    try {
      return (jsonDecode(utf8.decode(response.bodyBytes)) as Map)
          .cast<String, Object?>();
    } catch (_) {
      throw ApiException(
        0,
        'bad_response',
        'The server reply could not be read. Check the server address',
      );
    }
  }

  Future<ApiResult> get(
    String path, [
    Map<String, String> query = const {},
  ]) async {
    final key = '$base_url|$user_id|${_uri(path, query)}';
    try {
      final data = _decode(await _raw('GET', path, query: query));
      if (user_id != null) await db.save_cache(key, jsonEncode(data));
      return ApiResult(data);
    } on ApiException catch (error) {
      if (!error.is_network && error.status < 500) rethrow;
      final cached = await db.read_cache(key);
      if (cached == null) rethrow;
      return ApiResult(cached.$1, cached.$2);
    }
  }

  Future<Map<String, Object?>> send(
    String method,
    String path,
    Map<String, Object?> body, {
    String? idempotency_key,
  }) async => _decode(
    await _raw(
      method,
      path,
      bytes: utf8.encode(jsonEncode(body)),
      headers: {
        'content-type': 'application/json',
        if (idempotency_key != null) 'idempotency-key': idempotency_key,
      },
    ),
  );

  Future<Map<String, Object?>> post(
    String path, [
    Map<String, Object?> body = const {},
  ]) => send('POST', path, body);

  Future<Map<String, Object?>> put(String path, Map<String, Object?> body) =>
      send('PUT', path, body);

  Future<int> upload(List<int> bytes, String purpose) async =>
      _decode(
            await _raw(
              'POST',
              '/api/uploads',
              query: {'purpose': purpose},
              bytes: bytes,
              headers: {'content-type': 'application/octet-stream'},
            ),
          )['id']
          as int;

  Future<String> download_text(String path, Map<String, String> query) async =>
      utf8.decode((await _raw('GET', path, query: query)).bodyBytes);
}
