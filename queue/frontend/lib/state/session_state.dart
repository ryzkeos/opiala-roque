import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../services/local_api.dart';
import '../services/local_db.dart';
import '../services/token_store.dart';

enum SessionStage { loading, failed, setup, signed_out, change_password, ready }

class SessionState extends ChangeNotifier {
  late final LocalDb db;
  late final LocalApi api;
  final _tokens = TokenStore();
  SessionStage stage = SessionStage.loading;
  ThemeMode theme_mode = ThemeMode.dark;
  Map<String, Object?>? user;
  String shop_name = 'Money Collector Queue';
  bool _is_open = false;

  Role? get role =>
      user == null ? null : Role.values.byName(user!['role'] as String);
  int? get user_id => user?['id'] as int?;

  Future<void> start() async {
    stage = SessionStage.loading;
    notifyListeners();
    try {
      if (!_is_open) {
        db = await LocalDb.open();
        api = LocalApi(db.engine)..on_session_problem = _handle_session_problem;
        _is_open = true;
      }
      theme_mode = await db.read_setting('theme') == 'light'
          ? ThemeMode.light
          : ThemeMode.dark;
      final needs_setup = await load_shop_config();
      api.token = needs_setup ? null : await _tokens.read();
      if (needs_setup) {
        stage = SessionStage.setup;
      } else if (api.token == null) {
        stage = SessionStage.signed_out;
      } else {
        _apply_user((await api.get('/api/me')).data);
      }
    } on AppException catch (error) {
      stage = error.status == 401
          ? SessionStage.signed_out
          : SessionStage.failed;
    } catch (error) {
      debugPrint('startup failed: ${error.runtimeType}');
      stage = SessionStage.failed;
    }
    notifyListeners();
  }

  Future<bool> load_shop_config() async {
    final config = (await api.get('/api/public/config')).data;
    shop_name = config['shop_name'] as String;
    notifyListeners();
    return config['needs_setup'] == true;
  }

  void _apply_user(Map<String, Object?> next) {
    user = next;
    stage = next['must_change_password'] == 1
        ? SessionStage.change_password
        : SessionStage.ready;
  }

  Future<void> reload_user() async {
    _apply_user((await api.get('/api/me')).data);
    notifyListeners();
  }

  Future<void> set_up_admin(Map<String, Object?> values) async {
    await api.post('/api/setup', values);
    await login(values['username'] as String, values['password'] as String);
  }

  Future<void> login(String username, String password) async {
    api.token = null;
    final reply = await api.post('/api/auth/login', {
      'username': username,
      'password': password,
    });
    api.token = reply['token'] as String;
    await _tokens.write(api.token!);
    _apply_user((reply['user'] as Map).cast<String, Object?>());
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await api.post('/api/auth/logout');
    } on AppException catch (error) {
      debugPrint('logout failed: ${error.code}');
    }
    await _sign_out();
  }

  Future<void> _sign_out() async {
    api.token = null;
    user = null;
    stage = SessionStage.signed_out;
    await _tokens.clear();
    notifyListeners();
  }

  void _handle_session_problem(String code) {
    if (code == 'password_change_required') {
      stage = SessionStage.change_password;
      notifyListeners();
    } else {
      _sign_out();
    }
  }

  Future<void> set_theme(ThemeMode mode) async {
    theme_mode = mode;
    notifyListeners();
    await db.write_setting('theme', mode == ThemeMode.light ? 'light' : 'dark');
  }
}
