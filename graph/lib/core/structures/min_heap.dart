class MinHeap<T> {
  MinHeap(this._compare);

  final int Function(T a, T b) _compare;
  final List<T> _items = <T>[];

  int get length => _items.length;

  bool get is_empty => _items.isEmpty;

  bool get is_not_empty => _items.isNotEmpty;

  void push(T value) {
    _items.add(value);
    _sift_up(_items.length - 1);
  }

  T peek() {
    if (_items.isEmpty) throw StateError('heap is empty');
    return _items.first;
  }

  T pop() {
    if (_items.isEmpty) throw StateError('heap is empty');
    final top = _items.first;
    final last = _items.removeLast();
    if (_items.isNotEmpty) {
      _items[0] = last;
      _sift_down(0);
    }
    return top;
  }

  void clear() => _items.clear();

  void _sift_up(int start) {
    var index = start;
    while (index > 0) {
      final parent = (index - 1) ~/ 2;
      if (_compare(_items[index], _items[parent]) >= 0) return;
      _swap(index, parent);
      index = parent;
    }
  }

  void _sift_down(int start) {
    var index = start;
    final count = _items.length;
    while (true) {
      final left = index * 2 + 1;
      final right = left + 1;
      var smallest = index;
      if (left < count && _compare(_items[left], _items[smallest]) < 0) {
        smallest = left;
      }
      if (right < count && _compare(_items[right], _items[smallest]) < 0) {
        smallest = right;
      }
      if (smallest == index) return;
      _swap(index, smallest);
      index = smallest;
    }
  }

  void _swap(int a, int b) {
    final held = _items[a];
    _items[a] = _items[b];
    _items[b] = held;
  }
}
