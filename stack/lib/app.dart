import 'package:flutter/material.dart';

import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/array_gate_screen.dart';
import 'features/auth/login_screen.dart';
import 'shell/main_shell.dart';

class PesoStackApp extends StatefulWidget {
  const PesoStackApp({super.key});

  @override
  State<PesoStackApp> createState() => _PesoStackAppState();
}

class _PesoStackAppState extends State<PesoStackApp>
    with WidgetsBindingObserver {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _state.init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed) _state.resumed();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: Builder(
        builder: (context) {
          final state = AppScope.of(context);
          return MaterialApp(
            title: 'Peso Stack',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: state.theme_mode,
            home: const _AppGate(),
          );
        },
      ),
    );
  }
}

class _AppGate extends StatelessWidget {
  const _AppGate();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    switch (state.status) {
      case AppStatus.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case AppStatus.not_installed:
      case AppStatus.not_ready:
      case AppStatus.update_needed:
        return ArrayGateScreen(status: state.status);
      case AppStatus.signed_out:
        return const LoginScreen();
      case AppStatus.signed_in:
        return const MainShell();
    }
  }
}
