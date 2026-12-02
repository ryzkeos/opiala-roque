import 'package:flutter/material.dart';

import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/setup_screen.dart';
import 'shell/main_shell.dart';

class PesoGraphApp extends StatefulWidget {
  const PesoGraphApp({super.key});

  @override
  State<PesoGraphApp> createState() => _PesoGraphAppState();
}

class _PesoGraphAppState extends State<PesoGraphApp>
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
    final gate = _state.gate;
    final blocked =
        gate == Gate.not_installed ||
        gate == Gate.outdated ||
        gate == Gate.not_ready;
    if (lifecycle == AppLifecycleState.resumed && blocked) {
      _state.check_provider();
    }
    if (lifecycle == AppLifecycleState.resumed && _state.signed_in) {
      _state.refresh_sellers();
      _state.refresh_user();
      if (_state.location_issue != null) _state.locate();
    }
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
            title: 'Peso Graph',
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
    switch (state.gate) {
      case Gate.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case Gate.not_installed:
      case Gate.outdated:
      case Gate.not_ready:
        return const SetupScreen();
      case Gate.signed_out:
        return const LoginScreen();
      case Gate.signed_in:
        return const MainShell();
    }
  }
}
