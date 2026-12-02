import 'package:flutter_test/flutter_test.dart';
import 'package:peso_graph/core/structures/min_heap.dart';

void main() {
  test('heap pops values from smallest to largest', () {
    final heap = MinHeap<int>((a, b) => a.compareTo(b));
    for (final value in [9, 3, 7, 1, 8, 2, 5]) {
      heap.push(value);
    }
    expect(heap.length, 7);
    expect(heap.peek(), 1);
    final order = <int>[];
    while (heap.is_not_empty) {
      order.add(heap.pop());
    }
    expect(order, [1, 2, 3, 5, 7, 8, 9]);
    expect(heap.is_empty, isTrue);
  });

  test('heap keeps duplicates and works after clear', () {
    final heap = MinHeap<int>((a, b) => a.compareTo(b));
    heap.push(4);
    heap.push(4);
    heap.push(2);
    expect(heap.pop(), 2);
    expect(heap.pop(), 4);
    expect(heap.pop(), 4);
    heap.push(6);
    heap.clear();
    expect(heap.is_empty, isTrue);
  });

  test('empty heap throws on peek and pop', () {
    final heap = MinHeap<int>((a, b) => a.compareTo(b));
    expect(heap.peek, throwsStateError);
    expect(heap.pop, throwsStateError);
  });

  test('heap orders by a custom comparator', () {
    final heap = MinHeap<String>((a, b) => b.length.compareTo(a.length));
    heap.push('aa');
    heap.push('aaaa');
    heap.push('a');
    expect(heap.pop(), 'aaaa');
    expect(heap.pop(), 'aa');
  });
}
