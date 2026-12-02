import 'dart:collection';

class PageStack<T> extends Iterable<T> {
  PageStack();

  final List<T> _items = [];

  void push(T value) => _items.add(value);

  T pop() {
    if (_items.isEmpty) throw StateError('the stack is empty');
    return _items.removeLast();
  }

  T peek() {
    if (_items.isEmpty) throw StateError('the stack is empty');
    return _items.last;
  }

  @override
  int get length => _items.length;

  @override
  bool get isEmpty => _items.isEmpty;

  @override
  bool get isNotEmpty => _items.isNotEmpty;

  bool get is_empty => _items.isEmpty;

  void clear() => _items.clear();

  List<T> pop_until(bool Function(T value) keep) {
    final removed = <T>[];
    while (_items.isNotEmpty && !keep(_items.last)) {
      removed.add(_items.removeLast());
    }
    return removed;
  }

  T replace_top(T value) {
    if (_items.isEmpty) throw StateError('the stack is empty');
    final old = _items.last;
    _items[_items.length - 1] = value;
    return old;
  }

  @override
  Iterator<T> get iterator => UnmodifiableListView(_items.reversed.toList()).iterator;
}
