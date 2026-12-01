import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/theme/app_theme.dart';

class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final gate = state.gate;
    final (icon, title, message) = switch (gate) {
      Gate.not_installed => (
        Icons.download_for_offline_outlined,
        'Peso Collector Not Found',
        state.gate_message,
      ),
      Gate.outdated => (
        Icons.system_update_alt_rounded,
        'Update Peso Collector',
        'This version of Peso Collector is too old for Peso Graph. Update it, open it once, then try again.',
      ),
      _ => (
        Icons.sync_problem_rounded,
        'Open Peso Collector Once',
        'Peso Collector needs to finish updating its data. Open it once, then come back.',
      ),
    };
    final can_open = gate != Gate.not_installed;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.page_padding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EmptyState(icon: icon, title: title, message: message),
                FitRow(
                  actions: [
                    if (can_open)
                      FitAction(
                        label: 'Open App',
                        icon: Icons.open_in_new_rounded,
                        on_pressed: () => state.client.open_array(),
                      ),
                    FitAction(
                      label: 'Try Again',
                      icon: Icons.refresh_rounded,
                      outlined: can_open,
                      on_pressed: state.check_provider,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
