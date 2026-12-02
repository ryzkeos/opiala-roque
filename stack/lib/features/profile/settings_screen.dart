import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/menu_row.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _open_collector(BuildContext context) async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final opened = await state.client.open_array();
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open Peso Collector.')),
      );
    }
  }

  void _log_out(BuildContext context) {
    final state = AppScope.read(context);
    Navigator.of(context).popUntil((route) => route.isFirst);
    state.sign_out();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          28,
        ),
        children: [
          LabelText('Account', style: text.titleMedium),
          const SizedBox(height: 10),
          MenuRow(
            label: 'Edit Profile',
            icon: Icons.person_outline_rounded,
            on_tap: () => _open_collector(context),
          ),
          const SizedBox(height: 10),
          MenuRow(
            label: 'Open Peso Collector',
            icon: Icons.open_in_new_rounded,
            on_tap: () => _open_collector(context),
          ),
          const SizedBox(height: 22),
          LabelText('Appearance', style: text.titleMedium),
          const SizedBox(height: 10),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: LabelText('System'),
                icon: Icon(Icons.brightness_auto_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: LabelText('Light'),
                icon: Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: LabelText('Dark'),
                icon: Icon(Icons.dark_mode_outlined),
              ),
            ],
            selected: {state.theme_mode},
            onSelectionChanged: (selection) =>
                state.set_theme_mode(selection.first),
          ),
          const SizedBox(height: 22),
          MenuRow(
            label: 'Log Out',
            icon: Icons.logout_rounded,
            destructive: true,
            on_tap: () => _log_out(context),
          ),
          const SizedBox(height: 22),
          Text(
            'Peso Stack 0.3.1. Your catalog marks stay on this phone and your account stays in Peso Collector.',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
