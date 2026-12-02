import 'min_heap.dart';
import 'road_graph.dart';

class _Entry {
  const _Entry(this.node, this.meters);

  final int node;
  final double meters;
}

class ShortestPaths {
  ShortestPaths._(this.source, this._dist, this._prev, this._settled);

  final int source;
  final Map<int, double> _dist;
  final Map<int, int> _prev;
  final Set<int> _settled;

  factory ShortestPaths.run(
    RoadGraph graph,
    int source, {
    Set<int>? targets,
    double Function(int from, GraphEdge edge)? weight,
  }) {
    final dist = <int, double>{source: 0};
    final prev = <int, int>{};
    final settled = <int>{};
    final pending = targets == null || targets.isEmpty ? null : {...targets};
    final heap = MinHeap<_Entry>((a, b) => a.meters.compareTo(b.meters));
    heap.push(_Entry(source, 0));
    while (heap.is_not_empty) {
      final current = heap.pop();
      if (settled.contains(current.node)) continue;
      if (current.meters > (dist[current.node] ?? double.infinity)) continue;
      settled.add(current.node);
      if (pending != null) {
        pending.remove(current.node);
        if (pending.isEmpty) break;
      }
      for (final edge in graph.edges_from(current.node)) {
        if (settled.contains(edge.to)) continue;
        final next =
            current.meters +
            (weight == null ? edge.meters : weight(current.node, edge));
        if (next < (dist[edge.to] ?? double.infinity)) {
          dist[edge.to] = next;
          prev[edge.to] = current.node;
          heap.push(_Entry(edge.to, next));
        }
      }
    }
    return ShortestPaths._(source, dist, prev, settled);
  }

  bool reached(int id) => _settled.contains(id);

  double? distance_to(int id) => reached(id) ? _dist[id] : null;

  List<int>? path_to(int id) {
    if (!reached(id)) return null;
    final path = <int>[id];
    var current = id;
    while (current != source) {
      final before = _prev[current];
      if (before == null) return null;
      path.add(before);
      current = before;
    }
    return path.reversed.toList();
  }
}
