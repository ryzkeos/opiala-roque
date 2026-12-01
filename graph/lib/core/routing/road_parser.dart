import 'dart:convert';

import '../geo/geo.dart';
import '../structures/road_graph.dart';

RoadGraph parse_roads(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, dynamic>) return RoadGraph();
  return RoadParser.parse(decoded);
}

class RoadParser {
  RoadParser._();

  static const Set<String> _forward_only = {'yes', 'true', '1'};
  static const Set<String> _backward_only = {'-1', 'reverse'};

  static int? _as_int(Object? value) => value is num ? value.toInt() : null;

  static int oneway_direction(Map<String, dynamic> tags) {
    final oneway = '${tags['oneway'] ?? ''}'.toLowerCase();
    if (_forward_only.contains(oneway)) return 1;
    if (_backward_only.contains(oneway)) return -1;
    if (oneway == 'no') return 0;
    final junction = '${tags['junction'] ?? ''}';
    if (junction == 'roundabout' || junction == 'circular') return 1;
    final highway = '${tags['highway'] ?? ''}';
    if (highway == 'motorway' || highway == 'motorway_link') return 1;
    return 0;
  }

  static RoadGraph parse(Map<String, dynamic> json) {
    final graph = RoadGraph();
    final elements = json['elements'];
    if (elements is! List) return graph;
    for (final element in elements) {
      if (element is! Map || element['type'] != 'way') continue;
      final ids = element['nodes'];
      final geometry = element['geometry'];
      if (ids is! List || geometry is! List) continue;
      if (ids.length != geometry.length || ids.length < 2) continue;
      final tags = element['tags'] is Map
          ? Map<String, dynamic>.from(element['tags'] as Map)
          : <String, dynamic>{};
      final direction = oneway_direction(tags);
      final name = '${tags['name'] ?? tags['ref'] ?? ''}';
      for (var i = 0; i < ids.length; i++) {
        final id = _as_int(ids[i]);
        final point = geometry[i];
        if (id == null || point is! Map) continue;
        final lat = point['lat'];
        final lon = point['lon'];
        if (lat is num && lon is num) {
          graph.add_node(id, lat.toDouble(), lon.toDouble());
        }
      }
      for (var i = 0; i < ids.length - 1; i++) {
        final a = _as_int(ids[i]);
        final b = _as_int(ids[i + 1]);
        if (a == null || b == null) continue;
        final from = graph.node(a);
        final to = graph.node(b);
        if (from == null || to == null) continue;
        final meters = distance_m(from.lat, from.lng, to.lat, to.lng);
        graph.add_road(
          a,
          b,
          meters,
          name: name,
          forward: direction >= 0,
          backward: direction <= 0,
        );
      }
    }
    return graph;
  }
}
