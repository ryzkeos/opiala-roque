import 'dart:collection';

class _Node<T> {
  _Node(this.value);

  final T value;
  _Node<T>? next;
}

class LineQueue<T> extends IterableBase<T> {
  LineQueue();

  factory LineQueue.from(Iterable<T> values) {
    final queue = LineQueue<T>();
    for (final value in values) {
      queue.enqueue(value);
    }
    return queue;
  }

  _Node<T>? _head;
  _Node<T>? _tail;
  int _length = 0;

  @override
  int get length => _length;

  bool get is_empty => _length == 0;

  bool get is_not_empty => _length > 0;

  void enqueue(T value) {
    final node = _Node<T>(value);
    final tail = _tail;
    if (tail == null) {
      _head = node;
    } else {
      tail.next = node;
    }
    _tail = node;
    _length++;
  }

  T dequeue() {
    final head = _head;
    if (head == null) throw StateError('The line is empty.');
    _head = head.next;
    if (_head == null) _tail = null;
    _length--;
    return head.value;
  }

  T peek() {
    final head = _head;
    if (head == null) throw StateError('The line is empty.');
    return head.value;
  }

  T? peek_or_null() => _head?.value;

  int remove_where(bool Function(T value) test) {
    var removed = 0;
    _Node<T>? previous;
    var current = _head;
    while (current != null) {
      final next = current.next;
      if (test(current.value)) {
        if (previous == null) {
          _head = next;
        } else {
          previous.next = next;
        }
        if (identical(current, _tail)) _tail = previous;
        _length--;
        removed++;
      } else {
        previous = current;
      }
      current = next;
    }
    return removed;
  }

  int index_where(bool Function(T value) test) {
    var index = 0;
    for (final value in this) {
      if (test(value)) return index;
      index++;
    }
    return -1;
  }

  int index_of(T target) => index_where((value) => value == target);

  int people_ahead_of(T target) => index_of(target);

  void clear() {
    _head = null;
    _tail = null;
    _length = 0;
  }

  @override
  Iterator<T> get iterator => _LineIterator<T>(_head);
}

class _LineIterator<T> implements Iterator<T> {
  _LineIterator(this._next);

  _Node<T>? _next;
  T? _current;

  @override
  T get current => _current as T;

  @override
  bool moveNext() {
    final node = _next;
    if (node == null) return false;
    _current = node.value;
    _next = node.next;
    return true;
  }
}
