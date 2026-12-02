import 'dart:math' as math;

import '../geo/geo.dart';

class GraphNode {
  const GraphNode(this.id, this.lat, this.lng);

  final int id;
  final double lat;
  final double lng;
}

class GraphEdge {
  const GraphEdge(this.to, this.meters, this.name);

  final int to;
  final double meters;
  final String name;
}

class NodeHit {
  const NodeHit(this.id, this.meters);

  final int id;
  final double meters;
}

class RoadGraph {
  final Map<int, GraphNode> _nodes = <int, GraphNode>{};
  final Map<int, List<GraphEdge>> _out = <int, List<GraphEdge>>{};
  final Map<int, int> _in_degree = <int, int>{};
  int _edge_count = 0;

  int get node_count => _nodes.length;

  int get edge_count => _edge_count;

  Iterable<GraphNode> get nodes => _nodes.values;

  bool has_node(int id) => _nodes.containsKey(id);

  GraphNode? node(int id) => _nodes[id];

  void add_node(int id, double lat, double lng) {
    _nodes.putIfAbsent(id, () => GraphNode(id, lat, lng));
  }

  void add_edge(int from, int to, double meters, {String name = ''}) {
    if (from == to || !_nodes.containsKey(from) || !_nodes.containsKey(to)) {
      return;
    }
    final list = _out.putIfAbsent(from, () => <GraphEdge>[]);
    list.add(GraphEdge(to, meters, name));
    _in_degree[to] = (_in_degree[to] ?? 0) + 1;
    _edge_count++;
  }

  void add_road(
    int a,
    int b,
    double meters, {
    String name = '',
    bool forward = true,
    bool backward = true,
  }) {
    if (forward) add_edge(a, b, meters, name: name);
    if (backward) add_edge(b, a, meters, name: name);
  }

  List<GraphEdge> edges_from(int id) => _out[id] ?? const <GraphEdge>[];

  GraphEdge? edge_between(int from, int to) {
    GraphEdge? best;
    for (final edge in edges_from(from)) {
      if (edge.to != to) continue;
      if (best == null || edge.meters < best.meters) best = edge;
    }
    return best;
  }

  NodeHit? nearest(
    double lat,
    double lng, {
    bool need_out = false,
    bool need_in = false,
  }) {
    final cos_lat = math.cos(lat * math.pi / 180);
    int? best_id;
    var best_score = double.infinity;
    for (final node in _nodes.values) {
      if (need_out && edges_from(node.id).isEmpty) continue;
      if (need_in && (_in_degree[node.id] ?? 0) == 0) continue;
      final dy = node.lat - lat;
      final dx = (node.lng - lng) * cos_lat;
      final score = dx * dx + dy * dy;
      if (score < best_score) {
        best_score = score;
        best_id = node.id;
      }
    }
    if (best_id == null) return null;
    final found = _nodes[best_id]!;
    return NodeHit(best_id, distance_m(lat, lng, found.lat, found.lng));
  }
}
