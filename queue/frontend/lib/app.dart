import 'package:flutter/material.dart';

import 'components/common/states.dart';
import 'pages/auth/login_page.dart';
import 'pages/auth/password_page.dart';
import 'pages/auth/setup_page.dart';
import 'pages/role_home.dart';
import 'state/app_scope.dart';
import 'state/session_state.dart';
import 'theme/app_theme.dart';

class QueueApp extends StatefulWidget {
  const QueueApp({super.key});

  @override
  State<QueueApp> createState() => _QueueAppState();
}

class _QueueAppState extends State<QueueApp> {
  final _session = SessionState();
  final _navigator = GlobalKey<NavigatorState>();
  SessionStage _last_stage = SessionStage.loading;

  @override
  void initState() {
    super.initState();
    _session.addListener(_close_pages_on_stage_change);
    _session.start();
  }

  void _close_pages_on_stage_change() {
    if (_session.stage == _last_stage) return;
    _last_stage = _session.stage;
    _navigator.currentState?.popUntil((route) => route.isFirst);
  }

  @override
  void dispose() {
    _session.removeListener(_close_pages_on_stage_change);
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    session: _session,
    child: ListenableBuilder(
      listenable: _session,
      builder: (context, _) => MaterialApp(
        navigatorKey: _navigator,
        title: 'Money Collector Queue',
        debugShowCheckedModeBanner: false,
        theme: build_theme(Brightness.light),
        darkTheme: build_theme(Brightness.dark),
        themeMode: _session.theme_mode,
        home: switch (_session.stage) {
          SessionStage.loading => const Scaffold(
            body: SafeArea(
              child: Padding(padding: EdgeInsets.all(16), child: Skeleton()),
            ),
          ),
          SessionStage.failed => Scaffold(
            body: ErrorState(
              message: 'The app could not start',
              on_retry: _session.start,
            ),
          ),
          SessionStage.setup => const SetupPage(),
          SessionStage.signed_out => const LoginPage(),
          SessionStage.change_password => const PasswordPage(is_forced: true),
          SessionStage.ready => RoleHome(
            key: ValueKey(_session.user_id),
            role: _session.role!,
          ),
        },
      ),
    ),
  );
}
