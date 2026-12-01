import 'dart:convert';

import 'package:http/http.dart' as http;

class RouteException implements Exception {
  const RouteException(this.message);

  final String message;

  @override
  String toString() => message;
}

class Corridor {
  const Corridor({
    required this.from_lat,
    required this.from_lng,
    required this.to_lat,
    required this.to_lng,
    required this.radius_m,
  });

  final double from_lat;
  final double from_lng;
  final double to_lat;
  final double to_lng;
  final double radius_m;
}

class OverpassQuery {
  OverpassQuery._();

  static const String highways =
      'motorway|trunk|primary|secondary|tertiary|unclassified|residential|living_street|road|motorway_link|trunk_link|primary_link|secondary_link|tertiary_link';

  static String _fixed(double value) => value.toStringAsFixed(6);

  static String build(List<Corridor> corridors) {
    final filter =
        '["highway"~"^($highways)\$"]["access"!~"^(private|no)\$"]["motor_vehicle"!~"^(private|no)\$"]';
    final buffer = StringBuffer('[out:json][timeout:25];\n(\n');
    for (final corridor in corridors) {
      final line =
          '${_fixed(corridor.from_lat)},${_fixed(corridor.from_lng)},${_fixed(corridor.to_lat)},${_fixed(corridor.to_lng)}';
      buffer.writeln('  way$filter(around:${corridor.radius_m.round()},$line);');
    }
    buffer.write(');\nout geom qt;');
    return buffer.toString();
  }
}

class OverpassClient {
  OverpassClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const List<String> endpoints = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
  ];

  static const Map<String, String> _headers = {
    'User-Agent': 'PesoGraph/0.1 (com.ryzkeos.peso_graph)',
  };

  Future<String> roads(List<Corridor> corridors) async {
    final query = OverpassQuery.build(corridors);
    for (final endpoint in endpoints) {
      try {
        final response = await _client
            .post(Uri.parse(endpoint), headers: _headers, body: {'data': query})
            .timeout(const Duration(seconds: 45));
        if (response.statusCode == 200) {
          return utf8.decode(response.bodyBytes);
        }
      } catch (_) {
        continue;
      }
    }
    throw const RouteException(
      'The road map could not be loaded. Check your internet and try again.',
    );
  }
}
