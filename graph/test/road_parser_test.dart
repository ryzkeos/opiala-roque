import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:peso_graph/core/routing/overpass_client.dart';
import 'package:peso_graph/core/routing/road_parser.dart';

const String sample = '''
{
  "elements": [
    {
      "type": "way",
      "id": 100,
      "nodes": [1, 2, 3],
      "geometry": [
        {"lat": 14.6000, "lon": 120.9800},
        {"lat": 14.6000, "lon": 120.9810},
        {"lat": 14.6000, "lon": 120.9820}
      ],
      "tags": {"highway": "residential", "name": "Rizal Street"}
    },
    {
      "type": "way",
      "id": 101,
      "nodes": [3, 4],
      "geometry": [
        {"lat": 14.6000, "lon": 120.9820},
        {"lat": 14.6010, "lon": 120.9820}
      ],
      "tags": {"highway": "tertiary", "oneway": "yes", "ref": "N1"}
    },
    {
      "type": "way",
      "id": 102,
      "nodes": [4, 5],
      "geometry": [
        {"lat": 14.6010, "lon": 120.9820},
        {"lat": 14.6010, "lon": 120.9830}
      ],
      "tags": {"highway": "primary", "oneway": "-1"}
    },
    {
      "type": "way",
      "id": 103,
      "nodes": [8, 9, 10],
      "geometry": [
        {"lat": 14.7000, "lon": 120.9800},
        {"lat": 14.7000, "lon": 120.9810}
      ],
      "tags": {"highway": "residential"}
    },
    {"type": "node", "id": 55, "lat": 14.6, "lon": 120.98}
  ]
}
''';

void main() {
  test('parser builds nodes and directed edges from ways', () {
    final graph = RoadParser.parse(jsonDecode(sample) as Map<String, dynamic>);
    expect(graph.node_count, 5);
    expect(graph.edge_count, 6);
    expect(graph.edge_between(1, 2)!.name, 'Rizal Street');
    expect(graph.edge_between(2, 1), isNotNull);
    expect(graph.edge_between(3, 4)!.name, 'N1');
    expect(graph.edge_between(4, 3), isNull);
    expect(graph.edge_between(5, 4), isNotNull);
    expect(graph.edge_between(4, 5), isNull);
    expect(graph.has_node(8), isFalse);
  });

  test('parser measures edges in meters', () {
    final graph = RoadParser.parse(jsonDecode(sample) as Map<String, dynamic>);
    final meters = graph.edge_between(1, 2)!.meters;
    expect(meters, closeTo(107.8, 2));
  });

  test('parse_roads handles empty and odd documents', () {
    expect(parse_roads('{"elements": []}').node_count, 0);
    expect(parse_roads('{}').node_count, 0);
    expect(parse_roads('[]').node_count, 0);
  });

  test('oneway rules cover roundabouts, motorways and explicit tags', () {
    expect(RoadParser.oneway_direction({'oneway': 'yes'}), 1);
    expect(RoadParser.oneway_direction({'oneway': '-1'}), -1);
    expect(RoadParser.oneway_direction({'oneway': 'no'}), 0);
    expect(RoadParser.oneway_direction({'junction': 'roundabout'}), 1);
    expect(RoadParser.oneway_direction({'highway': 'motorway'}), 1);
    expect(
      RoadParser.oneway_direction({'highway': 'motorway', 'oneway': 'no'}),
      0,
    );
    expect(RoadParser.oneway_direction({'highway': 'residential'}), 0);
  });

  test('overpass query lists one corridor per target', () {
    final query = OverpassQuery.build(const [
      Corridor(
        from_lat: 14.6,
        from_lng: 120.98,
        to_lat: 14.61,
        to_lng: 120.99,
        radius_m: 1200,
      ),
      Corridor(
        from_lat: 14.6,
        from_lng: 120.98,
        to_lat: 14.62,
        to_lng: 120.97,
        radius_m: 2000,
      ),
    ]);
    expect(query.startsWith('[out:json][timeout:25];'), isTrue);
    expect(query.contains('(around:1200,14.600000,120.980000,14.610000,120.990000)'), isTrue);
    expect(query.contains('(around:2000,14.600000,120.980000,14.620000,120.970000)'), isTrue);
    expect(query.contains('["highway"~"^(motorway|trunk|primary'), isTrue);
    expect(query.endsWith('out geom qt;'), isTrue);
  });
}
