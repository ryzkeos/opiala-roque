import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/menu_row.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/user_avatar.dart';
import 'place_picker_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<String?>? _avatar;
  String? _avatar_key;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => AppScope.read(context).load_my_place(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = AppScope.of(context).user;
    final key = user == null || !user.has_avatar
        ? ''
        : '${user.id}_${user.avatar}';
    if (key == _avatar_key) return;
    _avatar_key = key;
    _avatar = _load_avatar();
  }

  Future<String?> _load_avatar() async {
    final state = AppScope.read(context);
    final user = state.user;
    if (user == null || !user.has_avatar) return null;
    try {
      return await state.client
          .avatar_path(state.token ?? '', user.id, user.avatar);
    } catch (_) {
      return null;
    }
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

  void _open_place() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PlacePickerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final user = state.user;
    final place = state.my_place;
    final sellers = state.sellers.length;
    final items = state.sellers.fold<int>(
      0,
      (sum, seller) => sum + seller.item_count,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.refresh_sellers,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          28,
        ),
        children: [
          if (user != null)
            FutureBuilder<String?>(
              future: _avatar,
              builder: (context, snapshot) {
                final photo = snapshot.data;
                return Center(
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          UserAvatar(
                            name: user.full_name,
                            size: 96,
                            photo: photo,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Tooltip(
                              message: 'Edit Photo',
                              child: InkWell(
                                onTap: () => state.client.open_array(),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: scheme.primary,
                                    border: Border.all(
                                      color: scheme.surface,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.edit_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      MarqueeText(
                        user.full_name,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                        text_align: TextAlign.center,
                      ),
                      const SizedBox(height: 2),
                      MarqueeText(
                        user.email,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                        text_align: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: () => state.client.open_array(),
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: LabelText(
                          user.has_avatar ? 'Change Photo' : 'Upload Photo',
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: '$sellers',
                  label: 'Sellers',
                  on_tap: () => state.go_to_tab(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: StatTile(value: '$items', label: 'Items')),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: place == null ? 'Not Set' : 'Set',
                  label: 'Meeting Point',
                  highlight: place != null,
                  on_tap: _open_place,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Meeting Point'),
          const SizedBox(height: 8),
          AppCard(
            on_tap: _open_place,
            color: place == null ? null : scheme.secondaryContainer,
            border_color:
                place == null ? null : AppColors.accent.withAlpha(140),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: place == null
                        ? scheme.primaryContainer
                        : AppColors.accent,
                  ),
                  child: Icon(
                    place == null
                        ? Icons.add_location_alt_outlined
                        : Icons.location_on_rounded,
                    size: 20,
                    color: place == null ? scheme.primary : AppColors.ink,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LabelText(
                        place == null
                            ? 'Set Your Meeting Point'
                            : 'Change Meeting Point',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      LabelText(
                        place == null
                            ? 'Buyers see it while you have an item for sale.'
                            : (place.label.isEmpty
                                ? 'Pinned On The Map'
                                : place.label),
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant),
              ],
            ),
          ),
          const SizedBox(height: 18),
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
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: LabelText('Dark'),
                ),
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
            on_tap: _confirm_log_out,
          ),
          const SizedBox(height: 20),
          Text(
            'Peso Graph 0.2.1. Map data from OpenStreetMap contributors.',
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
