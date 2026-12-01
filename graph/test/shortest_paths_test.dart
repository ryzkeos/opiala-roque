import 'package:flutter_test/flutter_test.dart';
import 'package:peso_graph/core/structures/road_graph.dart';
import 'package:peso_graph/core/structures/shortest_paths.dart';

RoadGraph square() {
  final graph = RoadGraph();
  for (var i = 1; i <= 5; i++) {
    graph.add_node(i, 14.6 + i * 0.001, 120.98);
  }
  graph.add_road(1, 2, 10);
  graph.add_road(2, 3, 10);
  graph.add_road(1, 4, 5);
  graph.add_road(4, 3, 30);
  graph.add_road(3, 5, 4);
  return graph;
}

void main() {
  test('dijkstra finds the shortest distance and path', () {
    final paths = ShortestPaths.run(square(), 1);
    expect(paths.distance_to(3), 20);
    expect(paths.path_to(3), [1, 2, 3]);
    expect(paths.distance_to(5), 24);
    expect(paths.path_to(5), [1, 2, 3, 5]);
    expect(paths.distance_to(1), 0);
    expect(paths.path_to(1), [1]);
  });

  test('dijkstra follows one way edges only forward', () {
    final graph = RoadGraph();
    for (var i = 1; i <= 3; i++) {
      graph.add_node(i, 14.6, 120.98 + i * 0.001);
    }
    graph.add_edge(1, 2, 10);
    graph.add_edge(2, 3, 10);
    expect(ShortestPaths.run(graph, 1).distance_to(3), 20);
    final back = ShortestPaths.run(graph, 3);
    expect(back.reached(1), isFalse);
    expect(back.path_to(1), isNull);
    expect(back.distance_to(1), isNull);
  });

  test('dijkstra takes the longer one way detour when it is the only way', () {
    final graph = RoadGraph();
    for (var i = 1; i <= 4; i++) {
      graph.add_node(i, 14.6, 120.98 + i * 0.001);
    }
    graph.add_edge(1, 2, 1);
    graph.add_edge(2, 3, 1);
    graph.add_edge(3, 1, 1);
    graph.add_edge(1, 4, 50);
    graph.add_edge(4, 3, 50);
    final paths = ShortestPaths.run(graph, 3);
    expect(paths.distance_to(2), 2);
    expect(paths.path_to(2), [3, 1, 2]);
    expect(paths.distance_to(4), 51);
  });

  test('dijkstra stops once every target is settled', () {
    final paths = ShortestPaths.run(square(), 1, targets: {2});
    expect(paths.reached(2), isTrue);
    expect(paths.distance_to(2), 10);
    expect(paths.reached(5), isFalse);
  });

  test('graph snaps to the nearest node that has the needed edges', () {
    final graph = RoadGraph();
    graph.add_node(1, 14.6000, 120.9800);
    graph.add_node(2, 14.6010, 120.9800);
    graph.add_node(3, 14.6020, 120.9800);
    graph.add_edge(2, 3, 100);
    final plain = graph.nearest(14.6001, 120.9800)!;
    expect(plain.id, 1);
    final with_out = graph.nearest(14.6001, 120.9800, need_out: true)!;
    expect(with_out.id, 2);
    final with_in = graph.nearest(14.6001, 120.9800, need_in: true)!;
    expect(with_in.id, 3);
    expect(RoadGraph().nearest(14.6, 120.98), isNull);
  });

  test('graph ignores edges to unknown nodes and loops', () {
    final graph = RoadGraph();
    graph.add_node(1, 14.6, 120.98);
    graph.add_edge(1, 2, 5);
    graph.add_edge(1, 1, 5);
    expect(graph.edge_count, 0);
    graph.add_node(2, 14.6, 120.981);
    graph.add_road(1, 2, 5, name: 'Main St');
    expect(graph.edge_count, 2);
    expect(graph.edge_between(1, 2)!.name, 'Main St');
    expect(graph.edge_between(2, 1)!.meters, 5);
    expect(graph.edge_between(1, 9), isNull);
  });
}
