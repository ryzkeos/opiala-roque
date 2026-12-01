import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:shared_preferences/shared_preferences.dart';

class CollectedStore extends ChangeNotifier {
  static const String key = 'old_money_collected';

  Set<String> _ids = <String>{};
  bool ready = false;

  Set<String> get ids => _ids;

  int get count => _ids.length;

  bool has(String id) => _ids.contains(id);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _ids = (prefs.getStringList(key) ?? const <String>[]).toSet();
    ready = true;
    notifyListeners();
  }

  Future<void> toggle(String id) async {
    final next = Set<String>.of(_ids);
    if (!next.remove(id)) next.add(id);
    _ids = next;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, next.toList()..sort());
  }
}
