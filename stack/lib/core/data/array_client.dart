import 'dart:convert';

import 'package:flutter/services.dart';

import 'array_exception.dart';
import 'models.dart';

typedef ArrayTransport = Future<String> Function(String method, String request);

class ArrayClient {
  ArrayClient({ArrayTransport? transport})
      : _transport = transport ?? _channel_transport;

  static const MethodChannel _channel = MethodChannel('peso_stack/array');
  static const String base_uri = 'content://com.ryzkeos.peso_collector.queue';
  static const int required_version = 2;

  final ArrayTransport _transport;

  String? token;

  static Future<String> _channel_transport(
      String method, String request) async {
    try {
      final result = await _channel.invokeMethod<String>('call', {
        'method': method,
        'request': request,
      });
      return result ?? '';
    } on PlatformException {
      throw const ArrayException(
        'array_not_ready',
        'Open Peso Collector once, then try again.',
      );
    } on MissingPluginException {
      throw const ArrayException(
        'array_not_ready',
        'Open Peso Collector once, then try again.',
      );
    }
  }

  Future<bool> is_installed() async {
    try {
      return await _channel.invokeMethod<bool>('is_installed') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> open_array() async {
    try {
      return await _channel.invokeMethod<bool>('open_array') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<Map<String, dynamic>> _call(
    String method, [
    Map<String, Object?> request = const {},
    bool authorized = true,
  ]) async {
    final body = <String, Object?>{...request};
    if (authorized) {
      final current = token;
      if (current == null || current.isEmpty) {
        throw const ArrayException('unauthorized', 'Sign in again.');
      }
      body['token'] = current;
    }
    final raw = await _transport(method, jsonEncode(body));
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw const ArrayException(
        'bad_response',
        'Peso Collector sent an unreadable answer.',
      );
    }
    final map = as_map(decoded);
    if (map['ok'] == true) return as_map(map['data']);
    final error = as_map(map['error']);
    final message = as_text(error['message']);
    throw ArrayException(
      as_text(error['code']).isEmpty ? 'failed' : as_text(error['code']),
      message.isEmpty ? 'Something went wrong. Try again.' : message,
    );
  }

  Future<int> ping() async =>
      as_int((await _call('ping', {}, false))['version']);

  Future<AppUser> sign_in(String email, String password) async {
    final data = await _call(
        'sign_in',
        {
          'email': email.trim(),
          'password': password,
        },
        false);
    token = as_text(data['token']);
    return AppUser.from_json(data['user']);
  }

  Future<AppUser> sign_up({
    required String full_name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final data = await _call(
        'sign_up',
        {
          'full_name': full_name.trim(),
          'email': email.trim(),
          'mobile': mobile.trim(),
          'password': password,
        },
        false);
    token = as_text(data['token']);
    return AppUser.from_json(data['user']);
  }

  Future<void> sign_out() async {
    final current = token;
    if (current == null || current.isEmpty) return;
    try {
      await _call('sign_out', {'token': current}, false);
    } finally {
      token = null;
    }
  }

  Future<AppUser> me() async => AppUser.from_json((await _call('me'))['user']);

  Future<CollectorsPage> list_collectors({
    String query = '',
    int limit = 10,
    int offset = 0,
  }) async {
    final data = await _call('list_collectors', {
      if (query.trim().isNotEmpty) 'query': query.trim(),
      'limit': limit,
      'offset': offset,
    });
    return CollectorsPage.from_json(data);
  }

  Future<Collection> get_collection(int user_id) async =>
      Collection.from_json(await _call('get_collection', {'user_id': user_id}));

  Future<SlotView> get_slot(int user_id, int slot_index) async =>
      SlotView.from_json(
        await _call('get_slot', {'user_id': user_id, 'slot_index': slot_index}),
      );

  Future<Item> get_item(int item_id) async =>
      Item.from_json((await _call('get_item', {'item_id': item_id}))['item']);

  Future<String?> avatar_path(int user_id, [String? version]) async {
    final current = token;
    if (current == null || current.isEmpty) return null;
    final uri =
        '$base_uri/avatar/$user_id?token=${Uri.encodeQueryComponent(current)}&v=${Uri.encodeQueryComponent(version ?? '')}';
    try {
      return await _channel.invokeMethod<String>('read_photo', {'uri': uri});
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<String?> photo_path(int item_id, PhotoSide side) async {
    final current = token;
    if (current == null || current.isEmpty) return null;
    final uri =
        '$base_uri/photo/$item_id/${side == PhotoSide.front ? 'front' : 'back'}?token=${Uri.encodeQueryComponent(current)}';
    try {
      return await _channel.invokeMethod<String>('read_photo', {'uri': uri});
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
