import 'page_stack.dart';

class CatalogHistory {
  CatalogHistory(this.root_id) {
    _back.push(root_id);
  }

  final String root_id;
  final PageStack<String> _back = PageStack<String>();
  final PageStack<String> _forward = PageStack<String>();

  String get current => _back.peek();

  int get depth => _back.length;

  int get forward_depth => _forward.length;

  bool get can_back => _back.length > 1;

  bool get can_forward => _forward.isNotEmpty;

  String? get previous {
    if (!can_back) return null;
    return _back.toList()[1];
  }

  String? get next => _forward.isEmpty ? null : _forward.peek();

  List<String> get back_trail => _back.toList();

  List<String> get forward_trail => _forward.toList();

  bool open(String id) {
    if (id == current) return false;
    if (id == next) return forward();
    _back.push(id);
    _forward.clear();
    return true;
  }

  bool back() {
    if (!can_back) return false;
    _forward.push(_back.pop());
    return true;
  }

  bool forward() {
    if (!can_forward) return false;
    _back.push(_forward.pop());
    return true;
  }

  int back_to(String id) {
    if (id == current || !_back.contains(id)) return 0;
    var moved = 0;
    while (_back.peek() != id) {
      _forward.push(_back.pop());
      moved++;
    }
    return moved;
  }

  int forward_to(String id) {
    if (id == current || !_forward.contains(id)) return 0;
    var moved = 0;
    while (_back.peek() != id) {
      _back.push(_forward.pop());
      moved++;
    }
    return moved;
  }

  void reset() {
    _back.clear();
    _forward.clear();
    _back.push(root_id);
  }
}
