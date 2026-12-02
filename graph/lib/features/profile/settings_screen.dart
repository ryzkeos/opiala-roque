import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/menu_row.dart';
import '../../core/widgets/section_header.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _confirm_log_out(BuildContext context) async {
    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('You can sign in again with the same account.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const LabelText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const LabelText('Log Out'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    navigator.popUntil((route) => route.isFirst);
    await state.sign_out();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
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
          const SectionHeader(title: 'Appearance'),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: LabelText('System'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: LabelText('Light'),
                ),
                ButtonSegment(value: ThemeMode.dark, label: LabelText('Dark')),
              ],
              selected: {state.theme_mode},
              onSelectionChanged: (value) => state.set_theme_mode(value.first),
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'App'),
          const SizedBox(height: 8),
          MenuRow(
            label: 'Open Peso Collector',
            icon: Icons.open_in_new_rounded,
            on_tap: () => state.client.open_array(),
          ),
          const SizedBox(height: 10),
          MenuRow(
            label: 'Log Out',
            icon: Icons.logout_rounded,
            destructive: true,
            on_tap: () => _confirm_log_out(context),
          ),
          const SizedBox(height: 20),
          Text(
            'Peso Graph 0.3.1. Map data from OpenStreetMap contributors.',
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
