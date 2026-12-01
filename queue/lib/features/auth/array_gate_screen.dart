import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fit_button.dart';
import '../../core/widgets/fit_row.dart';

class ArrayGateScreen extends StatelessWidget {
  const ArrayGateScreen({super.key, required this.status});

  final AppStatus status;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final (icon, title, message) = switch (status) {
      AppStatus.not_installed => (
        Icons.download_for_offline_outlined,
        'Peso Collector Needed',
        'Install Peso Collector on this phone, then come back.',
      ),
      AppStatus.update_needed => (
        Icons.system_update_alt_rounded,
        'Update Peso Collector',
        'Peso Queue needs a newer Peso Collector. Update it, open it once, then try again.',
      ),
      _ => (
        Icons.lock_open_rounded,
        'Open Peso Collector',
        'Open Peso Collector once so it can get ready, then try again.',
      ),
    };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.page_padding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                EmptyState(icon: icon, title: title, message: message),
                FitRow(
                  children: [
                    FitButton(
                      label: 'Open App',
                      icon: Icons.open_in_new_rounded,
                      outlined: true,
                      on_pressed: status == AppStatus.not_installed
                          ? null
                          : () => state.client.open_array(),
                    ),
                    FitButton(
                      label: 'Retry',
                      icon: Icons.refresh_rounded,
                      on_pressed: state.retry,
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
