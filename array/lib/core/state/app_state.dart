import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/chat_repository.dart';
import '../data/line_repository.dart';
import '../data/listing_repository.dart';
import '../data/mock_data.dart';
import '../data/models.dart';
import '../data/place_repository.dart';
import '../data/user_repository.dart';
import '../db/app_database.dart';
import '../storage/photo_store.dart';

class AppState extends ChangeNotifier {
  static const String _session_key = 'session_user_id';
  static const String _theme_key = 'theme_mode';

  late UserRepository users;
  late ListingRepository listings;
  late ChatRepository chats;
  late LineRepository lines;
  late PlaceRepository places;
  late MockData mock;
  SharedPreferences? _prefs;

  bool ready = false;
  Object? init_error;
  AppUser? user;
  int revision = 0;
  int tab_index = 0;
  ThemeMode theme_mode = ThemeMode.system;

  bool get signed_in => user != null;
  bool get is_admin => user?.is_admin ?? false;
  int get user_id => user!.id;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      await PhotoStore.init();
      final database = await AppDatabase.open();
      users = UserRepository(database.db);
      listings = ListingRepository(database.db, _changed);
      chats = ChatRepository(database.db, _changed);
      lines = LineRepository(database.db);
      places = PlaceRepository(database.db, _changed);
      mock = MockData(database.db, _changed);
      final saved_theme = prefs.getString(_theme_key);
      theme_mode = ThemeMode.values.firstWhere(
        (mode) => mode.name == saved_theme,
        orElse: () => ThemeMode.system,
      );
      final session_id = prefs.getInt(_session_key);
      if (session_id != null) {
        user = await users.by_id(session_id);
      }
    } catch (error) {
      init_error = error;
    }
    ready = true;
    notifyListeners();
  }

  Future<void> sign_up({
    required String full_name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final created = await users.create(
      full_name: full_name,
      email: email,
      mobile: mobile,
      password: password,
    );
    user = created;
    tab_index = 0;
    await _prefs?.setInt(_session_key, created.id);
    _changed();
  }

  Future<void> sign_in(String email, String password) async {
    final found = await users.sign_in(email, password);
    user = found;
    tab_index = 0;
    await _prefs?.setInt(_session_key, found.id);
    _changed();
  }

  Future<void> sign_out() async {
    user = null;
    tab_index = 0;
    await _prefs?.remove(_session_key);
    _changed();
  }

  Future<void> update_profile({
    required String full_name,
    required String mobile,
  }) async {
    final current = user;
    if (current == null) return;
    await users.update_profile(
      current.id,
      full_name: full_name,
      mobile: mobile,
    );
    user =
        current.copy_with(full_name: full_name.trim(), mobile: mobile.trim());
    _changed();
  }

  Future<void> set_avatar(String? name) async {
    final current = user;
    if (current == null) return;
    final old = current.avatar;
    final updated = await users.set_avatar(current.id, name);
    user = updated;
    _changed();
    if (old != null && old != name) {
      await PhotoStore.delete(old);
    }
  }

  Future<void> change_password({
    required String current_password,
    required String new_password,
  }) async {
    final current = user;
    if (current == null) return;
    await users.change_password(
      current.id,
      current_password: current_password,
      new_password: new_password,
    );
  }

  Future<void> set_theme_mode(ThemeMode mode) async {
    theme_mode = mode;
    await _prefs?.setString(_theme_key, mode.name);
    notifyListeners();
  }

  void go_to_tab(int index) {
    if (tab_index == index) return;
    tab_index = index;
    notifyListeners();
  }

  void refresh() => _changed();

  void _changed() {
    revision++;
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  }

  static AppState read(BuildContext context) {
    return context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
  }
}
