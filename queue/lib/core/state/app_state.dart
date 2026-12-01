import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/array_client.dart';
import '../data/models.dart';
import '../data/provider_array_client.dart';
import '../errors/app_exception.dart';

enum AppStatus {
  loading,
  not_installed,
  not_ready,
  update_needed,
  signed_out,
  signed_in,
}

class AppState extends ChangeNotifier {
  AppState({ArrayClient? client}) : client = client ?? ProviderArrayClient();

  static const String _theme_key = 'theme_mode';
  static const String _token_key = 'session_token';

  final ArrayClient client;

  SharedPreferences? _prefs;
  AppStatus status = AppStatus.loading;
  AppUser? user;
  String token = '';
  ThemeMode theme_mode = ThemeMode.system;
  int tab_index = 0;
  int refresh_tick = 0;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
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
      if (version < ProviderArrayClient.required_version) {
        _set(AppStatus.update_needed);
        return;
      }
    } on AppException catch (error) {
      _set(
        error.code == 'bad_request'
            ? AppStatus.update_needed
            : AppStatus.not_ready,
      );
      return;
    }
    final saved = _prefs?.getString(_token_key);
    if (saved == null || saved.isEmpty) {
      _set(AppStatus.signed_out);
      return;
    }
    try {
      user = await client.me(saved);
      token = saved;
      _enter();
    } on AppException catch (error) {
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
    tab_index = 0;
    refresh_tick++;
    _set(AppStatus.signed_in);
  }

  Future<void> _forget() async {
    token = '';
    user = null;
    await _prefs?.remove(_token_key);
  }

  Future<void> _accept(Session session) async {
    user = session.user;
    token = session.token;
    await _prefs?.setString(_token_key, token);
    _enter();
  }

  Future<void> sign_in(String email, String password) async {
    await _accept(await client.sign_in(email: email, password: password));
  }

  Future<void> sign_up({
    required String full_name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    await _accept(
      await client.sign_up(
        full_name: full_name,
        email: email,
        mobile: mobile,
        password: password,
      ),
    );
  }

  Future<void> sign_out() async {
    try {
      await client.sign_out(token);
    } on AppException {
      token = '';
    }
    await _forget();
    _set(AppStatus.signed_out);
  }

  Future<void> session_expired() async {
    if (status != AppStatus.signed_in) return;
    await _forget();
    _set(AppStatus.signed_out);
  }

  Future<T> run<T>(Future<T> Function(String token) call) async {
    try {
      return await call(token);
    } on AppException catch (error) {
      if (error.is_unauthorized) await session_expired();
      rethrow;
    }
  }

  void go_to_tab(int index) {
    if (index == tab_index) return;
    tab_index = index;
    notifyListeners();
  }

  void refresh() {
    refresh_tick++;
    notifyListeners();
  }

  void resumed() {
    if (status != AppStatus.signed_in) return;
    refresh();
    refresh_user();
  }

  Future<void> refresh_user() async {
    final current = token;
    try {
      final next = await client.me(current);
      if (token != current || status != AppStatus.signed_in) return;
      user = next;
      notifyListeners();
    } on AppException catch (error) {
      if (error.is_unauthorized && token == current) await session_expired();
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
