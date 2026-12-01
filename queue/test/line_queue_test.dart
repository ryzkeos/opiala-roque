import 'package:flutter_test/flutter_test.dart';
import 'package:peso_queue/core/structures/line_queue.dart';

void main() {
  group('LineQueue', () {
    test('starts empty', () {
      final queue = LineQueue<int>();
      expect(queue.is_empty, isTrue);
      expect(queue.length, equals(0));
      expect(queue.peek_or_null(), isNull);
    });

    test('dequeues in the order it enqueued', () {
      final queue = LineQueue<String>();
      queue.enqueue('a');
      queue.enqueue('b');
      queue.enqueue('c');
      expect(queue.length, equals(3));
      expect(queue.dequeue(), equals('a'));
      expect(queue.dequeue(), equals('b'));
      expect(queue.dequeue(), equals('c'));
      expect(queue.is_empty, isTrue);
    });

    test('peek shows the front without removing it', () {
      final queue = LineQueue<int>.from([5, 6]);
      expect(queue.peek(), equals(5));
      expect(queue.length, equals(2));
    });

    test('dequeue and peek on an empty line throw', () {
      final queue = LineQueue<int>();
      expect(() => queue.dequeue(), throwsA(isA<StateError>()));
      expect(() => queue.peek(), throwsA(isA<StateError>()));
    });

    test('iterates from the front to the back', () {
      final queue = LineQueue<int>.from([1, 2, 3, 4]);
      expect(queue.toList(), orderedEquals([1, 2, 3, 4]));
    });

    test('index_of counts the people ahead', () {
      final queue = LineQueue<String>.from(['ana', 'ben', 'cara']);
      expect(queue.index_of('ana'), equals(0));
      expect(queue.index_of('cara'), equals(2));
      expect(queue.people_ahead_of('ben'), equals(1));
      expect(queue.index_of('zed'), equals(-1));
    });

    test('remove_where removes from the front, middle and back', () {
      final queue = LineQueue<int>.from([1, 2, 3, 4, 5, 6]);
      expect(queue.remove_where((value) => value == 1), equals(1));
      expect(queue.remove_where((value) => value == 4), equals(1));
      expect(queue.remove_where((value) => value == 6), equals(1));
      expect(queue.toList(), orderedEquals([2, 3, 5]));
      expect(queue.length, equals(3));
    });

    test('remove_where keeps the back correct for the next enqueue', () {
      final queue = LineQueue<int>.from([1, 2, 3]);
      queue.remove_where((value) => value == 3);
      queue.enqueue(9);
      expect(queue.toList(), orderedEquals([1, 2, 9]));
    });

    test('remove_where can empty the line and it can be used again', () {
      final queue = LineQueue<int>.from([2, 4]);
      expect(queue.remove_where((value) => value.isEven), equals(2));
      expect(queue.is_empty, isTrue);
      queue.enqueue(7);
      expect(queue.peek(), equals(7));
      expect(queue.length, equals(1));
    });

    test('remove_where removes every match and reports the count', () {
      final queue = LineQueue<int>.from([1, 1, 2, 1]);
      expect(queue.remove_where((value) => value == 1), equals(3));
      expect(queue.toList(), orderedEquals([2]));
    });

    test('clear empties the line', () {
      final queue = LineQueue<int>.from([1, 2]);
      queue.clear();
      expect(queue.is_empty, isTrue);
      queue.enqueue(3);
      expect(queue.dequeue(), equals(3));
    });
  });
}
