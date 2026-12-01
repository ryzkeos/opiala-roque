import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peso_graph/core/data/models.dart';
import 'package:peso_graph/core/data/provider_client.dart';
import 'package:peso_graph/core/errors/app_exception.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('seller place reads the provider json', () {
    final place = SellerPlace.from_json({
      'owner_id': 3,
      'owner_name': 'Maria Santos',
      'lat': 14.7011,
      'lng': 120.983,
      'label': '',
      'item_count': 4,
      'updated_at': 1764000000000,
    });
    expect(place.owner_id, 3);
    expect(place.lat, 14.7011);
    expect(place.item_count, 4);
    expect(place.place_text, 'Meeting Point');
  });

  test('place item shows swap and price text', () {
    final sale = PlaceItem.from_json({
      'id': 12,
      'denomination': 'PHP 500',
      'series': 'New Design',
      'year': 1987,
      'condition': 'Uncirculated',
      'price': 4500,
      'offer': 'sale',
      'is_rare': true,
      'line_length': 2,
    });
    expect(sale.price_text, 'PHP 4,500');
    expect(sale.headline, 'PHP 500 - New Design 1987');
    expect(sale.is_rare, isTrue);
    expect(sale.is_swap, isFalse);
    final swap = PlaceItem.from_json({
      'id': 13,
      'denomination': '5 peso coin',
      'series': 'BSP',
      'year': 2018,
      'condition': 'Fine',
      'price': 0,
      'offer': 'swap',
      'is_rare': false,
      'line_length': 0,
    });
    expect(swap.price_text, 'For Swap');
    expect(swap.is_swap, isTrue);
  });

  group('provider client', () {
    const channel = MethodChannel('peso_graph/array');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('returns the data of an ok response and sends the request', () async {
      MethodCall? seen;
      messenger.setMockMethodCallHandler(channel, (call) async {
        seen = call;
        return jsonEncode({
          'ok': true,
          'data': {
            'place': {'lat': 14.5, 'lng': 120.9, 'label': 'Gate', 'updated_at': 5},
          },
        });
      });
      final place = await ProviderClient().set_place(
        'tok',
        lat: 14.5,
        lng: 120.9,
        label: 'Gate',
      );
      expect(place.label, 'Gate');
      expect(seen!.method, 'call');
      final args = seen!.arguments as Map;
      expect(args['authority'], ProviderClient.places_authority);
      expect(args['method'], 'set_place');
      final request = jsonDecode(args['request'] as String) as Map;
      expect(request['token'], 'tok');
      expect(request['lat'], 14.5);
    });

    test('turns an error response into an exception with its code', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        return jsonEncode({
          'ok': false,
          'error': {'code': 'unauthorized', 'message': 'Sign in again.'},
        });
      });
      await expectLater(
        ProviderClient().list_places('old'),
        throwsA(
          isA<AppException>()
              .having((error) => error.code, 'code', 'unauthorized')
              .having((error) => error.message, 'message', 'Sign in again.'),
        ),
      );
    });

    test('a null answer means Peso Collector is not reachable', () async {
      messenger.setMockMethodCallHandler(channel, (call) async => null);
      await expectLater(
        ProviderClient().ping(),
        throwsA(
          isA<AppException>().having(
            (error) => error.code,
            'code',
            'array_not_ready',
          ),
        ),
      );
    });

    test('an empty place list and a missing place are handled', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        return jsonEncode({'ok': true, 'data': {'place': null, 'places': []}});
      });
      final client = ProviderClient();
      expect(await client.my_place('tok'), isNull);
      expect(await client.list_places('tok'), isEmpty);
    });
  });
}
