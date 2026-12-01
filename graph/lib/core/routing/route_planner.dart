import 'dart:math' as math;

import 'package:flutter/foundation.dart' show compute;
import 'package:latlong2/latlong.dart';

import '../geo/geo.dart';
import '../structures/road_graph.dart';
import '../structures/shortest_paths.dart';
import 'local_roads.dart';
import 'overpass_client.dart';
import 'road_parser.dart';

class RouteTarget {
  const RouteTarget({
    required this.owner_id,
    required this.lat,
    required this.lng,
  });

  final int owner_id;
  final double lat;
  final double lng;
}

class RouteResult {
  const RouteResult({
    required this.owner_id,
    required this.meters,
    required this.points,
    required this.via,
  });

  final int owner_id;
  final double meters;
  final List<LatLng> points;
  final List<String> via;

  int get minutes => estimate_minutes(meters);
}

class RoutePlanner {
  RoutePlanner({OverpassClient? client}) : _client = client ?? OverpassClient();

  final OverpassClient _client;

  static const double max_straight_m = 30000;
  static const int nearest_count = 3;

  static double corridor_radius(double straight_m) =>
      (straight_m * 0.4).clamp(1000.0, 4000.0).toDouble();

  static double straight_m(LatLng from, RouteTarget target) =>
      distance_m(from.latitude, from.longitude, target.lat, target.lng);

  static List<RouteTarget> closest(
    LatLng from,
    List<RouteTarget> targets, {
    int count = nearest_count,
  }) {
    final ranked = List<RouteTarget>.of(targets)
      ..sort((a, b) => straight_m(from, a).compareTo(straight_m(from, b)));
    return ranked
        .where((target) => straight_m(from, target) <= max_straight_m)
        .take(count)
        .toList();
  }

  static RouteResult _build(
    RoadGraph graph,
    LatLng from,
    RouteTarget target,
    List<int> ids,
    double meters,
  ) {
    final points = <LatLng>[from];
    final lengths = <String, double>{};
    for (var i = 0; i < ids.length; i++) {
      final node = graph.node(ids[i])!;
      points.add(LatLng(node.lat, node.lng));
      if (i == 0) continue;
      final edge = graph.edge_between(ids[i - 1], ids[i]);
      if (edge != null && edge.name.isNotEmpty) {
        lengths[edge.name] = (lengths[edge.name] ?? 0) + edge.meters;
      }
    }
    points.add(LatLng(target.lat, target.lng));
    final names = lengths.keys.toList()
      ..sort((a, b) => lengths[b]!.compareTo(lengths[a]!));
    return RouteResult(
      owner_id: target.owner_id,
      meters: meters,
      points: points,
      via: names.take(3).toList(),
    );
  }

  static List<RouteResult> rank(
    RoadGraph graph,
    LatLng from,
    List<RouteTarget> targets, {
    double max_snap_m = double.infinity,
  }) {
    final source = graph.nearest(from.latitude, from.longitude, need_out: true);
    if (source == null || source.meters > max_snap_m) return const [];
    final hits = <RouteTarget, NodeHit>{};
    for (final target in targets) {
      final hit = graph.nearest(target.lat, target.lng, need_in: true);
      if (hit != null && hit.meters <= max_snap_m) hits[target] = hit;
    }
    if (hits.isEmpty) return const [];
    final paths = ShortestPaths.run(
      graph,
      source.id,
      targets: hits.values.map((hit) => hit.id).toSet(),
    );
    final results = <RouteResult>[];
    for (final entry in hits.entries) {
      final road = paths.distance_to(entry.value.id);
      if (road == null) continue;
      final ids = paths.path_to(entry.value.id);
      if (ids == null) continue;
      final total = road + source.meters + entry.value.meters;
      results.add(_build(graph, from, entry.key, ids, total));
    }
    results.sort((a, b) => a.meters.compareTo(b.meters));
    return results;
  }

  static RouteResult? solve(
    RoadGraph graph,
    LatLng from,
    List<RouteTarget> targets,
  ) {
    final ranked = rank(graph, from, targets);
    return ranked.isEmpty ? null : ranked.first;
  }

  Future<RouteResult> plan(LatLng from, List<RouteTarget> targets) async {
    if (targets.isEmpty) {
      throw const RouteException('There is no seller to route to.');
    }
    final local = await LocalRoads.graph();
    if (local != null) {
      final ranked = rank(
        local,
        from,
        targets,
        max_snap_m: LocalRoads.snap_limit_m,
      );
      if (ranked.isNotEmpty) return ranked.first;
    }
    final near = closest(from, targets);
    if (near.isEmpty) {
      throw const RouteException(
        'Every seller is too far away for a road path.',
      );
    }
    for (var attempt = 0; attempt < 2; attempt++) {
      final scale = math.pow(2, attempt).toDouble();
      final corridors = [
        for (final target in near)
          Corridor(
            from_lat: from.latitude,
            from_lng: from.longitude,
            to_lat: target.lat,
            to_lng: target.lng,
            radius_m: corridor_radius(straight_m(from, target)) * scale,
          ),
      ];
      final body = await _client.roads(corridors);
      final graph = await compute(parse_roads, body);
      final result = solve(graph, from, near);
      if (result != null) return result;
    }
    throw const RouteException(
      'No road path was found. The map data may be cut off near one of the points.',
    );
  }
}
