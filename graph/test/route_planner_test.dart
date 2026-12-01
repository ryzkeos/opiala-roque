import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:peso_graph/core/geo/geo.dart';
import 'package:peso_graph/core/routing/route_planner.dart';
import 'package:peso_graph/core/structures/road_graph.dart';

void connect(RoadGraph graph, int a, int b, {String name = ''}) {
  final from = graph.node(a)!;
  final to = graph.node(b)!;
  graph.add_road(
    a,
    b,
    distance_m(from.lat, from.lng, to.lat, to.lng),
    name: name,
  );
}

RoadGraph river_graph() {
  final graph = RoadGraph();
  graph.add_node(1, 14.6000, 120.9800);
  graph.add_node(2, 14.6000, 120.9820);
  graph.add_node(3, 14.6000, 120.9840);
  graph.add_node(4, 14.6010, 120.9800);
  graph.add_node(5, 14.6010, 120.9810);
  connect(graph, 1, 2, name: 'East Road');
  connect(graph, 2, 3, name: 'East Road');
  connect(graph, 3, 4, name: 'Bridge Road');
  connect(graph, 4, 5, name: 'Dead End');
  return graph;
}

const LatLng buyer = LatLng(14.6000, 120.9800);
const RouteTarget near_by_air = RouteTarget(
  owner_id: 1,
  lat: 14.6010,
  lng: 120.9810,
);
const RouteTarget near_by_road = RouteTarget(
  owner_id: 2,
  lat: 14.6000,
  lng: 120.9840,
);

void main() {
  test('closest ranks by straight distance and applies the cap', () {
    final ranked = RoutePlanner.closest(buyer, [near_by_road, near_by_air]);
    expect(ranked.map((target) => target.owner_id), [1, 2]);
    expect(RoutePlanner.closest(buyer, [near_by_road, near_by_air], count: 1).length, 1);
    const far = RouteTarget(owner_id: 3, lat: 15.5, lng: 121.5);
    expect(RoutePlanner.closest(buyer, [far]), isEmpty);
  });

  test('nearest by road beats nearest by air', () {
    final result = RoutePlanner.solve(river_graph(), buyer, [
      near_by_air,
      near_by_road,
    ])!;
    expect(result.owner_id, 2);
    expect(result.meters, closeTo(428, 6));
    expect(result.points.first, buyer);
    expect(result.points.last, const LatLng(14.6000, 120.9840));
    expect(result.via, ['East Road']);
    expect(result.minutes, 2);
  });

  test('a single target is routed along the full detour', () {
    final result = RoutePlanner.solve(river_graph(), buyer, [near_by_air])!;
    expect(result.owner_id, 1);
    expect(result.meters, greaterThan(900));
    expect(result.via.first, 'East Road');
    expect(result.via.length, 3);
  });

  test('solve gives nothing when no target can be reached', () {
    final graph = RoadGraph();
    graph.add_node(1, 14.6000, 120.9800);
    graph.add_node(2, 14.6000, 120.9810);
    graph.add_node(3, 14.6100, 120.9900);
    graph.add_node(4, 14.6100, 120.9910);
    connect(graph, 1, 2);
    connect(graph, 3, 4);
    final result = RoutePlanner.solve(graph, buyer, [
      const RouteTarget(owner_id: 9, lat: 14.6100, lng: 120.9910),
    ]);
    expect(result, isNull);
    expect(RoutePlanner.solve(RoadGraph(), buyer, [near_by_air]), isNull);
  });

  test('corridor radius is a share of the distance within limits', () {
    expect(RoutePlanner.corridor_radius(500), 1000);
    expect(RoutePlanner.corridor_radius(5000), 2000);
    expect(RoutePlanner.corridor_radius(20000), 4000);
  });
}
