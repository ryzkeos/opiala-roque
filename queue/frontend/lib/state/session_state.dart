import 'package:flutter/material.dart';
import 'package:queue_shared/queue_shared.dart';

import '../config/app_config.dart';
import '../services/api_client.dart';
import '../services/local_db.dart';
import '../services/sync_service.dart';
import '../services/token_store.dart';

enum SessionStage { loading, failed, signed_out, change_password, ready }

class SessionState extends ChangeNotifier {
  late final LocalDb db;
  late final ApiClient api;
  late final SyncService sync;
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
        api = ApiClient(
          db,
          await db.read_setting('server_url') ?? DEFAULT_API_URL,
        );
        sync = SyncService(db, api)..addListener(notifyListeners);
        api.on_session_problem = _handle_session_problem;
        _is_open = true;
      }
      theme_mode = await db.read_setting('theme') == 'light'
          ? ThemeMode.light
          : ThemeMode.dark;
      shop_name = await db.read_setting('shop_name') ?? shop_name;
      api.token = await _tokens.read();
      if (api.token == null) {
        stage = SessionStage.signed_out;
      } else {
        api.user_id = int.tryParse(await db.read_setting('user_id') ?? '');
        await _load_me();
      }
    } on ApiException catch (error) {
      stage = error.status == 401
          ? SessionStage.signed_out
          : SessionStage.failed;
    } catch (error) {
      debugPrint('startup failed: ${error.runtimeType}');
      stage = SessionStage.failed;
    }
    notifyListeners();
    await load_shop_name();
  }

  Future<void> load_shop_name() async {
    if (!_is_open) return;
    try {
      final config = (await api.get('/api/public/config')).data;
      shop_name = config['shop_name'] as String;
      await db.write_setting('shop_name', shop_name);
      notifyListeners();
    } on ApiException catch (error) {
      debugPrint('shop name not loaded: ${error.code}');
    }
  }

  Future<void> _load_me() async {
    _apply_user((await api.get('/api/me')).data);
    await sync.refresh_count();
    sync.flush();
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

  Future<void> login(String username, String password) async {
    api.token = null;
    final reply = await api.post('/api/auth/login', {
      'username': username,
      'password': password,
    });
    final next = (reply['user'] as Map).cast<String, Object?>();
    api.token = reply['token'] as String;
    api.user_id = next['id'] as int;
    await _tokens.write(api.token!);
    await db.write_setting('user_id', '${api.user_id}');
    _apply_user(next);
    notifyListeners();
    await sync.refresh_count();
    sync.flush();
  }

  Future<void> logout() async {
    try {
      await api.post('/api/auth/logout');
    } on ApiException catch (error) {
      debugPrint('logout not sent: ${error.code}');
    }
    await db.clear_cache();
    await _sign_out();
  }

  Future<void> _sign_out() async {
    api.token = null;
    api.user_id = null;
    user = null;
    stage = SessionStage.signed_out;
    await _tokens.clear();
    await sync.refresh_count();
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

  Future<void> set_server_url(String url) async {
    if (await db.outbox_size() > 0) {
      throw ApiException(
        409,
        'conflict',
        'Send or discard the waiting records before changing the server',
      );
    }
    api.base_url = url.replaceAll(RegExp(r'/+$'), '');
    await db.write_setting('server_url', api.base_url);
    await db.clear_cache();
    await load_shop_name();
  }
}
