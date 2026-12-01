import 'dart:convert';

import 'package:flutter/services.dart';

import '../errors/app_exception.dart';
import 'models.dart';

class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final AppUser user;
}

class ProviderClient {
  ProviderClient();

  static const MethodChannel _channel = MethodChannel('peso_graph/array');

  static const String queue_authority = 'com.ryzkeos.peso_collector.queue';
  static const String places_authority = 'com.ryzkeos.peso_collector.places';

  Future<bool> is_installed() async {
    final found = await _channel.invokeMethod<bool>('is_installed');
    return found ?? false;
  }

  Future<bool> open_array() async {
    final opened = await _channel.invokeMethod<bool>('open_array');
    return opened ?? false;
  }

  Future<Map<String, dynamic>> call(
    String authority,
    String method, [
    Map<String, Object?> request = const {},
  ]) async {
    final String? raw;
    try {
      raw = await _channel.invokeMethod<String>('call', {
        'authority': authority,
        'method': method,
        'request': jsonEncode(request),
      });
    } on PlatformException catch (error) {
      throw AppException(
        error.message ?? 'Peso Collector could not be reached.',
        code: 'array_not_ready',
      );
    }
    if (raw == null) {
      throw const AppException(
        'Peso Collector could not be reached.',
        code: 'array_not_ready',
      );
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const AppException('Peso Collector sent an unreadable answer.');
    }
    if (decoded['ok'] == true) {
      final data = decoded['data'];
      return data is Map<String, dynamic> ? data : <String, dynamic>{};
    }
    final error = decoded['error'];
    if (error is Map) {
      throw AppException(
        '${error['message'] ?? 'Something went wrong.'}',
        code: '${error['code'] ?? 'bad_request'}',
      );
    }
    throw const AppException('Something went wrong.');
  }

  Future<void> ping() async {
    await call(places_authority, 'ping');
  }

  AuthResult _auth(Map<String, dynamic> data) {
    return AuthResult(
      token: '${data['token']}',
      user: AppUser.from_json(data['user'] as Map<String, dynamic>),
    );
  }

  Future<AuthResult> sign_up({
    required String full_name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final data = await call(queue_authority, 'sign_up', {
      'full_name': full_name,
      'email': email,
      'mobile': mobile,
      'password': password,
    });
    return _auth(data);
  }

  Future<AuthResult> sign_in(String email, String password) async {
    final data = await call(queue_authority, 'sign_in', {
      'email': email,
      'password': password,
    });
    return _auth(data);
  }

  Future<void> sign_out(String token) async {
    await call(queue_authority, 'sign_out', {'token': token});
  }

  Future<AppUser> me(String token) async {
    final data = await call(queue_authority, 'me', {'token': token});
    return AppUser.from_json(data['user'] as Map<String, dynamic>);
  }

  Future<String?> avatar_path(String token, int user_id,
      [String? version]) async {
    final uri =
        'content://$queue_authority/avatar/$user_id?token=${Uri.encodeQueryComponent(token)}&v=${Uri.encodeQueryComponent(version ?? '')}';
    try {
      return await _channel.invokeMethod<String>('read_photo', {'uri': uri});
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<MyPlace?> my_place(String token) async {
    final data = await call(places_authority, 'my_place', {'token': token});
    final place = data['place'];
    return place is Map<String, dynamic> ? MyPlace.from_json(place) : null;
  }

  Future<MyPlace> set_place(
    String token, {
    required double lat,
    required double lng,
    required String label,
  }) async {
    final data = await call(places_authority, 'set_place', {
      'token': token,
      'lat': lat,
      'lng': lng,
      'label': label,
    });
    return MyPlace.from_json(data['place'] as Map<String, dynamic>);
  }

  Future<void> clear_place(String token) async {
    await call(places_authority, 'clear_place', {'token': token});
  }

  Future<List<SellerPlace>> list_places(String token) async {
    final data = await call(places_authority, 'list_places', {'token': token});
    final places = data['places'];
    if (places is! List) return const [];
    return places
        .whereType<Map<String, dynamic>>()
        .map(SellerPlace.from_json)
        .toList();
  }

  Future<SellerPlace> seller_place(String token, int owner_id) async {
    final data = await call(places_authority, 'seller_place', {
      'token': token,
      'owner_id': owner_id,
    });
    return SellerPlace.from_json(data['place'] as Map<String, dynamic>);
  }

  Future<List<PlaceItem>> place_items(String token, int owner_id) async {
    final data = await call(places_authority, 'place_items', {
      'token': token,
      'owner_id': owner_id,
    });
    final items = data['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(PlaceItem.from_json)
        .toList();
  }
}
