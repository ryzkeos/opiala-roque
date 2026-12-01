import 'package:flutter_test/flutter_test.dart';
import 'package:peso_stack/core/structures/page_stack.dart';

void main() {
  test('pop returns the last pushed value first', () {
    final stack = PageStack<int>()
      ..push(1)
      ..push(2)
      ..push(3);
    expect(stack.pop(), 3);
    expect(stack.pop(), 2);
    expect(stack.pop(), 1);
    expect(stack.is_empty, isTrue);
  });

  test('peek reads the top without removing it', () {
    final stack = PageStack<String>()
      ..push('a')
      ..push('b');
    expect(stack.peek(), 'b');
    expect(stack.length, 2);
  });

  test('pop and peek on an empty stack throw a state error', () {
    final stack = PageStack<int>();
    expect(stack.pop, throwsStateError);
    expect(stack.peek, throwsStateError);
    expect(() => stack.replace_top(1), throwsStateError);
  });

  test('iteration runs from the top down', () {
    final stack = PageStack<int>()
      ..push(1)
      ..push(2)
      ..push(3);
    expect(stack.toList(), [3, 2, 1]);
    expect(stack.first, 3);
  });

  test('pop_until keeps the matching frame and returns what it removed', () {
    final stack = PageStack<int>()
      ..push(1)
      ..push(2)
      ..push(3)
      ..push(4);
    final removed = stack.pop_until((value) => value == 2);
    expect(removed, [4, 3]);
    expect(stack.peek(), 2);
    expect(stack.length, 2);
  });

  test('pop_until empties the stack when nothing matches', () {
    final stack = PageStack<int>()
      ..push(1)
      ..push(2);
    expect(stack.pop_until((value) => value == 9), [2, 1]);
    expect(stack.is_empty, isTrue);
  });

  test('replace_top swaps the top and returns the old one', () {
    final stack = PageStack<int>()
      ..push(1)
      ..push(2);
    expect(stack.replace_top(5), 2);
    expect(stack.toList(), [5, 1]);
  });

  test('clear removes everything', () {
    final stack = PageStack<int>()
      ..push(1)
      ..push(2)
      ..clear();
    expect(stack.length, 0);
    expect(stack.isNotEmpty, isFalse);
  });
}
