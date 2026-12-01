import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../../features/catalog/old_money_catalog.dart';
import '../structures/catalog_history.dart';

class CatalogNavigator extends ChangeNotifier {
  CatalogNavigator() : _history = CatalogHistory(Catalog.root_id);

  final CatalogHistory _history;

  String get current_id => _history.current;

  CatalogNode get current => Catalog.by_id(_history.current) ?? Catalog.root;

  int get depth => _history.depth;

  int get forward_depth => _history.forward_depth;

  bool get can_back => _history.can_back;

  bool get can_forward => _history.can_forward;

  CatalogNode? get previous => _node(_history.previous);

  CatalogNode? get next => _node(_history.next);

  List<CatalogNode> get back_trail => _nodes(_history.back_trail);

  List<CatalogNode> get forward_trail => _nodes(_history.forward_trail);

  void open(String id) {
    if (Catalog.by_id(id) == null) return;
    if (_history.open(id)) notifyListeners();
  }

  bool back() {
    final moved = _history.back();
    if (moved) notifyListeners();
    return moved;
  }

  bool forward() {
    final moved = _history.forward();
    if (moved) notifyListeners();
    return moved;
  }

  void back_to(String id) {
    if (_history.back_to(id) > 0) notifyListeners();
  }

  void forward_to(String id) {
    if (_history.forward_to(id) > 0) notifyListeners();
  }

  void go_to(String id) {
    if (_history.back_trail.contains(id)) {
      back_to(id);
    } else if (_history.forward_trail.contains(id)) {
      forward_to(id);
    } else {
      open(id);
    }
  }

  void reset() {
    _history.reset();
    notifyListeners();
  }

  CatalogNode? _node(String? id) => id == null ? null : Catalog.by_id(id);

  List<CatalogNode> _nodes(List<String> ids) => [
    for (final id in ids)
      if (Catalog.by_id(id) != null) Catalog.by_id(id)!,
  ];
}
