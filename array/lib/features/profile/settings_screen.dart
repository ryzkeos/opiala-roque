import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/menu_row.dart';
import '../admin/mockup_screen.dart';
import 'edit_profile_screen.dart';
import 'profile_screen.dart';
import 'wishlist_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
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
            on_tap: () => _push(context, const EditProfileScreen()),
          ),
          const SizedBox(height: 10),
          MenuRow(
            label: 'Wishlist',
            icon: Icons.favorite_border_rounded,
            on_tap: () => _push(context, const WishlistScreen()),
          ),
          const SizedBox(height: 10),
          MenuRow(
            label: 'Manage Purchases',
            icon: Icons.receipt_long_outlined,
            on_tap: () => _push(context, const PurchasesScreen()),
          ),
          if (state.is_admin) ...[
            const SizedBox(height: 22),
            LabelText('Admin', style: text.titleMedium),
            const SizedBox(height: 10),
            MenuRow(
              label: 'Mockup Data',
              icon: Icons.science_outlined,
              on_tap: () => _push(context, const MockupScreen()),
            ),
          ],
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
            'Peso Collector 0.9.0. All data stays on this phone.',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
