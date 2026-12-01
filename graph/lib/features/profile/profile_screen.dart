import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/menu_row.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/user_avatar.dart';
import 'place_picker_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => AppScope.read(context).load_my_place(),
    );
  }

  Future<void> _confirm_log_out() async {
    final state = AppScope.read(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('You can sign in again with the same account.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const LabelText('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const LabelText('Log Out'),
          ),
        ],
      ),
    );
    if (ok == true) await state.sign_out();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final user = state.user;
    final place = state.my_place;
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
          if (user != null)
            AppCard(
              child: Row(
                children: [
                  UserAvatar(name: user.full_name, size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MarqueeText(
                          user.full_name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        LabelText(
                          user.email,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Meeting Point'),
          const SizedBox(height: 8),
          AppCard(
            on_tap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PlacePickerScreen()),
            ),
            child: Row(
              children: [
                Icon(
                  place == null
                      ? Icons.add_location_alt_outlined
                      : Icons.location_on_rounded,
                  color: scheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LabelText(
                    place == null
                        ? 'Set Where Buyers Meet You'
                        : (place.label.isEmpty ? 'Meeting Point Set' : place.label),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Theme'),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: LabelText('System')),
                ButtonSegment(value: ThemeMode.light, label: LabelText('Light')),
                ButtonSegment(value: ThemeMode.dark, label: LabelText('Dark')),
              ],
              selected: {state.theme_mode},
              onSelectionChanged: (value) => state.set_theme_mode(value.first),
            ),
          ),
          const SizedBox(height: 18),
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
            on_tap: _confirm_log_out,
          ),
          const SizedBox(height: 20),
          Text(
            'Peso Graph 0.1.0. Map data from OpenStreetMap contributors.',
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
