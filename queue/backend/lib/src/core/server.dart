import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:queue_shared/queue_shared.dart';

import '../ffi/crypto.dart';
import '../ffi/sqlite.dart';
import 'app.dart';
import 'errors.dart';
import 'request.dart';

typedef Handler = Object? Function(Context ctx);

class Route {
  Route(this.method, String pattern, this.handler,
      {this.roles = const [Role.admin, Role.collector, Role.payer],
      this.is_public = false,
      this.is_upload = false,
      this.is_transactional = true,
      this.allows_password_change = false})
      : segments = pattern.split('/');
  final String method;
  final List<String> segments;
  final Handler handler;
  final List<Role> roles;
  final bool is_public;
  final bool is_upload;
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

class RateLimiter {
  final _hits = <String, List<DateTime>>{};

  bool allow(String key, int limit, DateTime now) {
    final since = now.subtract(const Duration(minutes: 1));
    if (_hits.length > 10000) _hits.clear();
    final hits = _hits.putIfAbsent(key, () => [])
      ..removeWhere((time) => time.isBefore(since));
    if (hits.length >= limit) return false;
    hits.add(now);
    return true;
  }
}

const _MAX_JSON_BYTES = 64 * 1024;
const MAX_UPLOAD_BYTES = 4 * 1024 * 1024;

class ApiServer {
  ApiServer(this.app, this.routes, {required this.before_request});
  final App app;
  final List<Route> routes;
  final void Function(App app) before_request;
  final _limiter = RateLimiter();

  Future<HttpServer> start() async {
    final server = await HttpServer.bind(app.config.host, app.config.port);
    server.idleTimeout = const Duration(seconds: 30);
    server.listen((request) => unawaited(_handle(request)));
    return server;
  }

  Future<void> _handle(HttpRequest request) async {
    Reply reply;
    try {
      reply = await _dispatch(request);
    } on ApiError catch (error) {
      reply = Reply.json(error.to_json(), error.status);
    } on ValidationError catch (error) {
      reply = Reply.json(
          bad_request('Check the highlighted fields', error.fields).to_json(),
          400);
    } on SqliteError catch (error) {
      stderr.writeln('database error: ${error.message}');
      final api_error = error.is_constraint
          ? conflict('This change conflicts with an existing record')
          : ApiError(500, 'server_error', 'Something went wrong. Try again');
      reply = Reply.json(api_error.to_json(), api_error.status);
    } on TimeoutException {
      reply = Reply.json(
          ApiError(408, 'timeout', 'The request took too long').to_json(), 408);
    } catch (error, stack) {
      stderr.writeln('unhandled error: ${error.runtimeType}\n$stack');
      reply = Reply.json(
          ApiError(500, 'server_error', 'Something went wrong. Try again')
              .to_json(),
          500);
    }
    try {
      final response = request.response;
      response.statusCode = reply.status;
      response.headers
        ..set('content-type', reply.content_type)
        ..set('cache-control', 'no-store')
        ..set('x-content-type-options', 'nosniff');
      if (reply.file_name != null) {
        response.headers.set(
            'content-disposition', 'attachment; filename="${reply.file_name}"');
      }
      response.add(reply.bytes);
      await response.close();
    } on IOException {
      return;
    }
  }

  Future<Uint8List> _read_body(HttpRequest request, int limit) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in request.timeout(const Duration(seconds: 20))) {
      builder.add(chunk);
      if (builder.length > limit) {
        throw ApiError(413, 'too_large', 'The upload is too large');
      }
    }
    return builder.takeBytes();
  }

  String _client_address(HttpRequest request) {
    if (app.config.trust_proxy) {
      final forwarded = request.headers.value('x-forwarded-for');
      if (forwarded != null) return forwarded.split(',').last.trim();
    }
    return request.connectionInfo?.remoteAddress.address ?? 'unknown';
  }

  Future<Reply> _dispatch(HttpRequest request) async {
    final path = request.uri.path;
    Route? route;
    Map<String, String> params = {};
    for (final candidate in routes) {
      if (candidate.method != request.method) continue;
      final match = candidate.match(path);
      if (match != null) {
        route = candidate;
        params = match;
        break;
      }
    }
    if (route == null) throw not_found('Unknown address');

    final address = _client_address(request);
    final is_auth = path == '/api/auth/login' || path == '/api/auth/register';
    if (!_limiter.allow('${is_auth ? 'auth' : 'api'}:$address',
        is_auth ? 20 : 600, app.clock())) {
      throw ApiError(
          429, 'rate_limited', 'Too many requests. Wait a minute and retry');
    }

    final header = request.headers.value('authorization') ?? '';
    final token_hash =
        header.startsWith('Bearer ') ? sha256_hex(header.substring(7)) : null;
    Row? find_user() => token_hash == null
        ? null
        : app.db.first(
            'SELECT u.* FROM sessions s JOIN users u ON u.id = s.user_id '
            "WHERE s.token_hash = ? AND s.expires_at > ? AND u.status = 'active'",
            [token_hash, app.now()]);

    if (!route.is_public && find_user() == null) throw unauthorized();

    final raw = request.method == 'GET'
        ? Uint8List(0)
        : await _read_body(
            request, route.is_upload ? MAX_UPLOAD_BYTES : _MAX_JSON_BYTES);

    before_request(app);
    final user = find_user();
    if (!route.is_public) {
      if (user == null) throw unauthorized();
      if (user['must_change_password'] == 1 && !route.allows_password_change) {
        throw ApiError(403, 'password_change_required',
            'Change your temporary password first');
      }
      if (!route.roles.contains(Role.values.byName(user['role'] as String))) {
        throw forbidden();
      }
    }

    var body = <String, Object?>{};
    if (!route.is_upload && raw.isNotEmpty) {
      try {
        body = (jsonDecode(utf8.decode(raw)) as Map).cast<String, Object?>();
      } catch (_) {
        throw bad_request('The request could not be read');
      }
    }

    final ctx = Context(app,
        user: user,
        params: params,
        query: request.uri.queryParameters,
        body: body,
        raw: raw,
        token_hash: token_hash);
    final key = request.headers.value('idempotency-key');
    final matched = route;
    Reply execute() => _execute(
        ctx, matched, key, '$path\n${utf8.decode(raw, allowMalformed: true)}');
    return route.is_transactional ? app.db.transaction(execute) : execute();
  }

  Reply _execute(Context ctx, Route route, String? key, String fingerprint) {
    final is_replayable = key != null &&
        ctx.user != null &&
        route.method == 'POST' &&
        !route.is_upload &&
        route.is_transactional;
    String? request_hash;
    if (is_replayable) {
      if (key.length > 80) throw bad_request('The request key is too long');
      request_hash = sha256_hex(fingerprint);
      final saved = ctx.db.first(
          'SELECT * FROM idempotency_keys WHERE user_id = ? AND key = ?',
          [ctx.user_id, key]);
      if (saved != null) {
        if (saved['request_hash'] != request_hash) {
          throw conflict('This request key was already used');
        }
        return Reply.json(jsonDecode(saved['response'] as String));
      }
    }
    final result = route.handler(ctx);
    final reply = result is Reply ? result : Reply.json(result);
    if (is_replayable) {
      ctx.db.insert('idempotency_keys', {
        'user_id': ctx.user_id,
        'key': key,
        'request_hash': request_hash,
        'response': utf8.decode(reply.bytes),
        'created_at': app.now(),
      });
    }
    return reply;
  }
}
