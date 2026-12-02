import 'dart:convert';

import 'package:flutter/services.dart';

import '../errors/app_exception.dart';
import 'array_client.dart';
import 'models.dart';

typedef ArrayTransport = Future<String> Function(String method, String request);

class ProviderArrayClient implements ArrayClient {
  ProviderArrayClient({ArrayTransport? transport})
      : _transport = transport ?? _channel_transport;

  static const MethodChannel _channel = MethodChannel('peso_queue/array');
  static const String base_uri = 'content://com.ryzkeos.peso_collector.queue';
  static const int required_version = 4;

  final ArrayTransport _transport;

  static Future<String> _channel_transport(
      String method, String request) async {
    try {
      final result = await _channel.invokeMethod<String>('call', {
        'method': method,
        'request': request,
      });
      return result ?? '';
    } on PlatformException {
      throw const AppException(
        'Open Peso Collector once, then try again.',
        code: 'array_not_ready',
      );
    } on MissingPluginException {
      throw const AppException(
        'Open Peso Collector once, then try again.',
        code: 'array_not_ready',
      );
    }
  }

  Map<String, dynamic> _map(Object? value) {
    return value is Map<String, dynamic> ? value : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> _call(
    String method, [
    Map<String, Object?> request = const {},
  ]) async {
    final raw = await _transport(method, jsonEncode(request));
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw const AppException(
        'Peso Collector sent an unreadable answer.',
        code: 'bad_response',
      );
    }
    final map = _map(decoded);
    if (map['ok'] == true) return _map(map['data']);
    final error = _map(map['error']);
    final code = error['code']?.toString() ?? '';
    final message = error['message']?.toString() ?? '';
    throw AppException(
      message.isEmpty ? 'Something went wrong. Try again.' : message,
      code: code.isEmpty ? 'failed' : code,
    );
  }

  @override
  Future<bool> is_installed() async {
    try {
      return await _channel.invokeMethod<bool>('is_installed') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> open_array() async {
    try {
      return await _channel.invokeMethod<bool>('open_array') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<int> ping() async {
    final data = await _call('ping');
    final version = data['version'];
    return version is num ? version.toInt() : 0;
  }

  @override
  Future<Session> sign_up({
    required String full_name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final data = await _call('sign_up', {
      'full_name': full_name.trim(),
      'email': email.trim(),
      'mobile': mobile.trim(),
      'password': password,
    });
    return Session.from_json(data);
  }

  @override
  Future<Session> sign_in({
    required String email,
    required String password,
  }) async {
    final data = await _call('sign_in', {
      'email': email.trim(),
      'password': password,
    });
    return Session.from_json(data);
  }

  @override
  Future<void> sign_out(String token) async {
    await _call('sign_out', {'token': token});
  }

  @override
  Future<AppUser> me(String token) async {
    final data = await _call('me', {'token': token});
    return AppUser.from_json(_map(data['user']));
  }

  @override
  Future<List<Item>> list_items(
    String token, {
    String query = '',
    int? slot_index,
    int limit = 30,
    int offset = 0,
  }) async {
    final data = await _call('list_items', {
      'token': token,
      if (query.trim().isNotEmpty) 'query': query.trim(),
      if (slot_index != null) 'slot_index': slot_index,
      'limit': limit,
      'offset': offset,
    });
    final raw = data['items'];
    return [
      if (raw is List)
        for (final item in raw) Item.from_json(_map(item)),
    ];
  }

  @override
  Future<ItemDetail> get_item(String token, int item_id) async {
    final data = await _call('get_item', {'token': token, 'item_id': item_id});
    return ItemDetail.from_json(data);
  }

  @override
  Future<LineInfo> approve_buyer(
    String token,
    int item_id,
    int buyer_id, {
    String message = '',
  }) async {
    final data = await _call('approve_buyer', {
      'token': token,
      'item_id': item_id,
      'buyer_id': buyer_id,
      'message': message.trim(),
    });
    return LineInfo.from_json(_map(data['line'] ?? data));
  }

  @override
  Future<LineInfo> reject_buyer(
    String token,
    int item_id,
    int buyer_id, {
    String message = '',
  }) async {
    final data = await _call('reject_buyer', {
      'token': token,
      'item_id': item_id,
      'buyer_id': buyer_id,
      'message': message.trim(),
    });
    return LineInfo.from_json(_map(data['line'] ?? data));
  }

  @override
  Future<String?> avatar_path(String token, int user_id,
      [String? version]) async {
    final uri =
        '$base_uri/avatar/$user_id?token=${Uri.encodeQueryComponent(token)}&v=${Uri.encodeQueryComponent(version ?? '')}';
    try {
      return await _channel.invokeMethod<String>('read_photo', {'uri': uri});
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<LineInfo> join_line(
    String token,
    int item_id, {
    String message = '',
    int offer = 0,
  }) async {
    final data = await _call('join_line', {
      'token': token,
      'item_id': item_id,
      'message': message.trim(),
      'offer': offer,
    });
    return LineInfo.from_json(_map(data['line'] ?? data));
  }

  @override
  Future<LineInfo> send_message(
    String token,
    int item_id,
    int buyer_id,
    String message,
  ) async {
    final data = await _call('send_message', {
      'token': token,
      'item_id': item_id,
      'buyer_id': buyer_id,
      'message': message.trim(),
    });
    return LineInfo.from_json(_map(data['line'] ?? data));
  }

  @override
  Future<LineInfo> leave_line(String token, int item_id) async {
    final data =
        await _call('leave_line', {'token': token, 'item_id': item_id});
    return LineInfo.from_json(_map(data['line'] ?? data));
  }

  @override
  Future<List<MyLine>> my_lines(String token) async {
    final data = await _call('my_lines', {'token': token});
    final raw = data['entries'];
    return [
      if (raw is List)
        for (final entry in raw) MyLine.from_json(_map(entry)),
    ];
  }

  @override
  Future<List<OwnerLine>> owner_lines(String token) async {
    final data = await _call('owner_lines', {'token': token});
    final raw = data['lines'];
    return [
      if (raw is List)
        for (final line in raw) OwnerLine.from_json(_map(line)),
    ];
  }

  @override
  Future<String?> photo_path(String token, int item_id, PhotoSide side) async {
    final uri =
        '$base_uri/photo/$item_id/${side == PhotoSide.front ? 'front' : 'back'}?token=${Uri.encodeQueryComponent(token)}';
    try {
      return await _channel.invokeMethod<String>('read_photo', {'uri': uri});
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
