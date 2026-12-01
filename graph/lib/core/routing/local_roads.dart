import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;

import '../structures/road_graph.dart';
import 'road_parser.dart';

class LocalRoads {
  LocalRoads._();

  static const String asset = 'assets/roads/local_roads.json';
  static const double snap_limit_m = 800;

  static Future<RoadGraph?>? _graph;

  static Future<RoadGraph?> graph() => _graph ??= _load();

  static Future<RoadGraph?> _load() async {
    try {
      final body = await rootBundle.loadString(asset);
      final parsed = await compute(parse_roads, body);
      return parsed.node_count == 0 ? null : parsed;
    } catch (_) {
      return null;
    }
  }
}
