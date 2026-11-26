import 'package:flutter/material.dart';

import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'shell/main_shell.dart';

class PesoCollectorApp extends StatefulWidget {
  const PesoCollectorApp({super.key});

  @override
  State<PesoCollectorApp> createState() => _PesoCollectorAppState();
}

class _PesoCollectorAppState extends State<PesoCollectorApp> {
  final AppState _state = AppState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: MaterialApp(
        title: 'Peso Collectors',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        home: const _AppGate(),
      ),
    );
  }
}

class _AppGate extends StatelessWidget {
  const _AppGate();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return state.signed_in ? const MainShell() : const LoginScreen();
  }
}
