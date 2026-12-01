import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/menu_row.dart';
import '../../core/widgets/user_avatar.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          28,
        ),
        children: [
          AppCard(
            child: Row(
              children: [
                UserAvatar(name: user?.full_name ?? '', size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MarqueeText(
                        user?.full_name ?? '-',
                        style: text.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      LabelText(
                        user?.email ?? '-',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      LabelText(
                        user?.mobile ?? '-',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
            onSelectionChanged: (value) => state.set_theme_mode(value.first),
          ),
          const SizedBox(height: 22),
          MenuRow(
            label: 'Log Out',
            icon: Icons.logout_rounded,
            destructive: true,
            on_tap: state.sign_out,
          ),
          const SizedBox(height: 22),
          Text(
            'Peso Queue 0.1.0. Your lines and account stay in Peso Collector.',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
