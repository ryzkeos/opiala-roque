import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/array_client.dart';
import '../data/array_exception.dart';
import '../data/models.dart';
import '../data/stack_repository.dart';
import '../../features/catalog/collected_store.dart';
import '../navigation/catalog_navigator.dart';

enum AppStatus {
  loading,
  not_installed,
  not_ready,
  update_needed,
  signed_out,
  signed_in,
}

class AppState extends ChangeNotifier {
  AppState() {
    client = ArrayClient();
    repository = StackRepository(client);
  }

  static const String _theme_key = 'theme_mode';
  static const String _token_key = 'session_token';

  late final ArrayClient client;
  late final StackRepository repository;
  final CatalogNavigator catalog = CatalogNavigator();
  final CollectedStore collected = CollectedStore();

  SharedPreferences? _prefs;
  AppStatus status = AppStatus.loading;
  AppUser? user;
  ThemeMode theme_mode = ThemeMode.system;
  int tab_index = 0;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await collected.load();
    final saved_theme = _prefs?.getString(_theme_key);
    theme_mode = ThemeMode.values.firstWhere(
      (mode) => mode.name == saved_theme,
      orElse: () => ThemeMode.system,
    );
    await _start();
  }

  Future<void> retry() async {
    status = AppStatus.loading;
    notifyListeners();
    await _start();
  }

  Future<void> _start() async {
    if (!await client.is_installed()) {
      _set(AppStatus.not_installed);
      return;
    }
    try {
      final version = await client.ping();
      if (version < ArrayClient.required_version) {
        _set(AppStatus.update_needed);
        return;
      }
    } on ArrayException {
      _set(AppStatus.not_ready);
      return;
    }
    final saved = _prefs?.getString(_token_key);
    if (saved == null || saved.isEmpty) {
      _set(AppStatus.signed_out);
      return;
    }
    client.token = saved;
    try {
      user = await client.me();
      _enter();
    } on ArrayException catch (error) {
      if (error.code == 'array_not_ready') {
        _set(AppStatus.not_ready);
        return;
      }
      await _forget();
      _set(AppStatus.signed_out);
    }
  }

  void _set(AppStatus next) {
    status = next;
    notifyListeners();
  }

  void _enter() {
    repository.clear();
    catalog.reset();
    tab_index = 0;
    _set(AppStatus.signed_in);
  }

  Future<void> _forget() async {
    client.token = null;
    user = null;
    repository.clear();
    await _prefs?.remove(_token_key);
  }

  Future<void> sign_in(String email, String password) async {
    user = await client.sign_in(email, password);
    await _prefs?.setString(_token_key, client.token ?? '');
    _enter();
  }

  Future<void> sign_up({
    required String full_name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    user = await client.sign_up(
      full_name: full_name,
      email: email,
      mobile: mobile,
      password: password,
    );
    await _prefs?.setString(_token_key, client.token ?? '');
    _enter();
  }

  Future<void> sign_out() async {
    try {
      await client.sign_out();
    } on ArrayException {
      client.token = null;
    }
    await _forget();
    _set(AppStatus.signed_out);
  }

  Future<void> session_expired() async {
    if (status != AppStatus.signed_in) return;
    await _forget();
    _set(AppStatus.signed_out);
  }

  void go_to_tab(int index) {
    if (index == tab_index) return;
    tab_index = index;
    notifyListeners();
  }

  void resumed() {
    if (status != AppStatus.signed_in) return;
    repository.clear();
    refresh_user();
  }

  Future<void> refresh_user() async {
    final current = client.token;
    try {
      final next = await client.me();
      if (client.token != current || status != AppStatus.signed_in) return;
      user = next;
      notifyListeners();
    } on ArrayException catch (error) {
      if (error.code == 'unauthorized' && client.token == current) {
        await session_expired();
      }
    }
  }

  Future<void> set_theme_mode(ThemeMode mode) async {
    theme_mode = mode;
    await _prefs?.setString(_theme_key, mode.name);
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
