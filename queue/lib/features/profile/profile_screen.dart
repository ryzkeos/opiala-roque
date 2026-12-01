import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/menu_row.dart';
import '../../core/widgets/user_avatar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<String?>? _avatar;
  String? _avatar_key;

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
          .avatar_path(state.token, user.id, user.avatar);
    } catch (_) {
      return null;
    }
  }

  Future<void> _open_collector() async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final opened = await state.client.open_array();
    if (!opened && mounted) {
      messenger.showSnackBar(
        const SnackBar(
            content: Text('Open Peso Collector to edit your photo.')),
      );
    }
  }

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
                          name: user?.full_name ?? '',
                          size: 96,
                          photo: photo,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Tooltip(
                            message: 'Edit Photo',
                            child: InkWell(
                              onTap: _open_collector,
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
                      user?.full_name ?? '-',
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                      text_align: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    LabelText(
                      user?.email ?? '-',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                      text_align: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: _open_collector,
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: LabelText(
                        user?.has_avatar == true
                            ? 'Change Photo'
                            : 'Upload Photo',
                      ),
                    ),
                  ],
                ),
              );
            },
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
            'Peso Queue 0.2.0. Your lines and account stay in Peso Collector.',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
