import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:queue_shared/queue_shared.dart';

import 'app_core.dart';
import 'database.dart';
import 'errors.dart';
import 'request.dart';
import 'security.dart';

typedef Handler = FutureOr<Object?> Function(Context ctx);

const MAX_UPLOAD_BYTES = 4 * 1024 * 1024;

class Route {
  Route(
    this.method,
    String pattern,
    this.handler, {
    this.roles = const [Role.admin, Role.collector, Role.payer],
    this.is_public = false,
    this.is_transactional = true,
    this.allows_password_change = false,
  }) : segments = pattern.split('/');
  final String method;
  final List<String> segments;
  final Handler handler;
  final List<Role> roles;
  final bool is_public;
  final bool is_transactional;
  final bool allows_password_change;

  Map<String, String>? match(String path) {
    final parts = path.split('/');
    if (parts.length != segments.length) return null;
    final params = <String, String>{};
    for (var i = 0; i < parts.length; i++) {
      if (segments[i].startsWith(':')) {
        params[segments[i].substring(1)] = parts[i];
      } else if (segments[i] != parts[i]) {
        return null;
      }
    }
    return params;
  }
}

class LocalEngine {
  LocalEngine(
    this.app,
    this.routes, {
    required this.before_request,
    this.on_error,
  });
  final App app;
  final List<Route> routes;
  final Future<void> Function(App app) before_request;
  final void Function(Object error, StackTrace stack)? on_error;
  Future<void> _tail = Future<void>.value();

  Future<Reply> handle(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, Object?> body = const {},
    List<int>? raw,
    String? token,
  }) {
    final result = Completer<Reply>();
    _tail = _tail.then((_) async {
      try {
        result.complete(
          await _guarded(method, path, query, body, raw ?? Uint8List(0), token),
        );
      } catch (error, stack) {
        result.completeError(error, stack);
      }
    });
    return result.future;
  }

  Future<Reply> _guarded(
    String method,
    String path,
    Map<String, String> query,
    Map<String, Object?> body,
    List<int> raw,
    String? token,
  ) async {
    try {
      return await _dispatch(method, path, query, body, raw, token);
    } on ApiError {
      rethrow;
    } on ValidationError catch (error) {
      throw bad_request('Check the highlighted fields', error.fields);
    } on SqlError catch (error, stack) {
      if (error.is_constraint) {
        throw conflict('This change conflicts with an existing record');
      }
      on_error?.call(error, stack);
      throw ApiError(500, 'storage_error', 'Something went wrong. Try again');
    } catch (error, stack) {
      on_error?.call(error, stack);
      throw ApiError(500, 'app_error', 'Something went wrong. Try again');
    }
  }

  Future<Reply> _dispatch(
    String method,
    String path,
    Map<String, String> query,
    Map<String, Object?> body,
    List<int> raw,
    String? token,
  ) async {
    Route? route;
    var params = <String, String>{};
    for (final candidate in routes) {
      if (candidate.method != method) continue;
      final match = candidate.match(path);
      if (match != null) {
        route = candidate;
        params = match;
        break;
      }
    }
    if (route == null) throw not_found('Unknown action');
    if (raw.length > MAX_UPLOAD_BYTES) {
      throw ApiError(413, 'too_large', 'The photo is too large');
    }

    await before_request(app);
    final token_hash = token == null ? null : sha256_hex(token);
    final user = token_hash == null
        ? null
        : await app.db.first(
            'SELECT u.* FROM sessions s JOIN users u ON u.id = s.user_id '
            "WHERE s.token_hash = ? AND s.expires_at > ? AND u.status = 'active'",
            [token_hash, app.now()],
          );
    if (!route.is_public) {
      if (user == null) throw unauthorized();
      if (user['must_change_password'] == 1 && !route.allows_password_change) {
        throw ApiError(
          403,
          'password_change_required',
          'Change your temporary password first',
        );
      }
      if (!route.roles.contains(Role.values.byName(user['role'] as String))) {
        throw forbidden();
      }
    }

    final context = Context(
      app,
      user: user,
      params: params,
      query: query,
      body: (jsonDecode(jsonEncode(body)) as Map).cast<String, Object?>(),
      raw: raw,
      token_hash: token_hash,
    );
    final handler = route.handler;
    Future<Reply> execute() async {
      final value = await handler(context);
      return value is Reply ? value : Reply.json(value);
    }

    return route.is_transactional ? app.db.transaction(execute) : execute();
  }
}
