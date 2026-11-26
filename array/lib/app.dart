import 'package:flutter/material.dart';

import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/role_select_screen.dart';
import 'shell/main_shell.dart';

class PesoCollectorApp extends StatefulWidget {
  const PesoCollectorApp({super.key});

  @override
  State<PesoCollectorApp> createState() => _PesoCollectorAppState();
}

class _PesoCollectorAppState extends State<PesoCollectorApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    _state.init();
  }

  @override
  void dispose() {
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
            title: 'Peso Collectors',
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
    if (!state.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (state.init_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('The app could not start.\n${state.init_error}'),
          ),
        ),
      );
    }
    if (!state.signed_in) return const LoginScreen();
    if (state.needs_role) return const RoleSelectScreen();
    return const MainShell();
  }
}
