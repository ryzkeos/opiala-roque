import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../structures/page_stack.dart';
import 'stack_frame.dart';

class StackNavigator extends ChangeNotifier {
  StackNavigator() {
    _frames.push(const CollectorsFrame());
  }

  static const int recent_limit = 30;

  final PageStack<StackFrame> _frames = PageStack<StackFrame>();
  final PageStack<RecentItem> _recent = PageStack<RecentItem>();

  StackFrame get top => _frames.peek();

  int get depth => _frames.length;

  bool get can_go_back => _frames.length > 1;

  List<StackFrame> get frames => _frames.toList();

  List<RecentItem> get recent => _recent.toList();

  void open(StackFrame frame) {
    if (_frames.peek().same_as(frame)) return;
    _frames.push(frame);
    notifyListeners();
  }

  bool back() {
    if (_frames.length <= 1) return false;
    _frames.pop();
    notifyListeners();
    return true;
  }

  void replace_top(StackFrame frame) {
    if (_frames.peek().same_as(frame)) return;
    _frames.replace_top(frame);
    notifyListeners();
  }

  void pop_to(StackFrame target) {
    final removed = _frames.pop_until((frame) => identical(frame, target));
    if (_frames.is_empty) _frames.push(const CollectorsFrame());
    if (removed.isNotEmpty) notifyListeners();
  }

  void reset() {
    _frames.clear();
    _frames.push(const CollectorsFrame());
    notifyListeners();
  }

  void viewed(RecentItem item) {
    if (_recent.isNotEmpty && _recent.peek().item_id == item.item_id) return;
    final kept = _recent
        .toList()
        .reversed
        .where((entry) => entry.item_id != item.item_id)
        .toList();
    _recent.clear();
    for (final entry in kept) {
      _recent.push(entry);
    }
    _recent.push(item);
    while (_recent.length > recent_limit) {
      final all = _recent.toList().reversed.skip(1).toList();
      _recent.clear();
      for (final entry in all) {
        _recent.push(entry);
      }
    }
    notifyListeners();
  }

  void clear_recent() {
    if (_recent.is_empty) return;
    _recent.clear();
    notifyListeners();
  }
}
