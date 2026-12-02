import 'package:flutter_test/flutter_test.dart';
import 'package:peso_stack/core/structures/catalog_history.dart';

void main() {
  CatalogHistory history_with(List<String> pages) {
    final history = CatalogHistory('root');
    for (final page in pages) {
      history.open(page);
    }
    return history;
  }

  test('starts on the root with nothing to go back or forward to', () {
    final history = CatalogHistory('root');
    expect(history.current, 'root');
    expect(history.depth, 1);
    expect(history.can_back, isFalse);
    expect(history.can_forward, isFalse);
    expect(history.previous, isNull);
    expect(history.next, isNull);
  });

  test('open pushes the page and ignores the page already on top', () {
    final history = CatalogHistory('root');
    expect(history.open('a'), isTrue);
    expect(history.open('a'), isFalse);
    expect(history.current, 'a');
    expect(history.depth, 2);
    expect(history.previous, 'root');
  });

  test('back moves the top page to the forward stack and forward returns it', () {
    final history = history_with(['a', 'b']);
    expect(history.back(), isTrue);
    expect(history.current, 'a');
    expect(history.next, 'b');
    expect(history.forward_depth, 1);
    expect(history.forward(), isTrue);
    expect(history.current, 'b');
    expect(history.can_forward, isFalse);
  });

  test('back and forward do nothing at the ends', () {
    final history = CatalogHistory('root');
    expect(history.back(), isFalse);
    expect(history.forward(), isFalse);
    expect(history.current, 'root');
  });

  test('opening a new page clears the forward stack', () {
    final history = history_with(['a', 'b'])..back();
    expect(history.open('c'), isTrue);
    expect(history.can_forward, isFalse);
    expect(history.back_trail, ['c', 'a', 'root']);
  });

  test('opening the next forward page moves forward instead of pushing', () {
    final history = history_with(['a', 'b'])..back();
    expect(history.open('b'), isTrue);
    expect(history.current, 'b');
    expect(history.depth, 3);
    expect(history.can_forward, isFalse);
  });

  test('back_to pops down to a page and keeps the popped pages forward', () {
    final history = history_with(['a', 'b', 'c']);
    expect(history.back_to('a'), 2);
    expect(history.current, 'a');
    expect(history.forward_trail, ['b', 'c']);
    expect(history.back_to('missing'), 0);
    expect(history.back_to('a'), 0);
  });

  test('forward_to returns up to a page on the forward stack', () {
    final history = history_with(['a', 'b', 'c']);
    history.back_to('root');
    expect(history.forward_to('c'), 3);
    expect(history.current, 'c');
    expect(history.can_forward, isFalse);
    expect(history.forward_to('missing'), 0);
  });

  test('reset goes back to the root and clears both stacks', () {
    final history = history_with(['a', 'b'])..back();
    history.reset();
    expect(history.current, 'root');
    expect(history.depth, 1);
    expect(history.can_forward, isFalse);
  });
}
