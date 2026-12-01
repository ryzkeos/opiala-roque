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
import '../catalog/catalog_screen.dart' show load_collected;
import '../catalog/old_money_catalog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Set<String> _ids = const {};
  bool _ready = false;
  Future<String?>? _avatar;
  String? _avatar_key;

  @override
  void initState() {
    super.initState();
    _load();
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
      return await state.client.avatar_path(user.id, user.avatar);
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    final ids = await load_collected();
    if (!mounted) return;
    setState(() {
      _ids = ids;
      _ready = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    final scheme = Theme.of(context).colorScheme;
    final total = Catalog.root.total;
    final collected = Catalog.root.collected_in(_ids);
    final hard = Catalog.root.hard_left(_ids);
    final percent = total == 0 ? 0.0 : collected / total;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Appearance',
            onPressed: () => _show_appearance(context),
            icon: const Icon(Icons.settings_outlined),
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
                      user?.full_name ?? '-',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                      text_align: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    MarqueeText(
                      user?.email ?? '-',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                      text_align: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () => state.client.open_array(),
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
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: '$collected',
                  label: 'Collected',
                  on_tap: () => state.go_to_tab(0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: StatTile(value: '$total', label: 'Catalog')),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: '$hard',
                  label: 'Hard Left',
                  highlight: true,
                  on_tap: () => state.go_to_tab(0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppCard(
            on_tap: () => state.go_to_tab(0),
            color: scheme.secondaryContainer,
            border_color: AppColors.accent.withAlpha(140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accent,
                      ),
                      child: const Icon(
                        Icons.account_balance_rounded,
                        color: AppColors.ink,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: MarqueeText(
                        '$collected of $total Pieces Collected',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    LabelText(
                      'Open >',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _ready ? percent : 0,
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 6),
                LabelText(
                  '${(percent * 100).round()}% of the old money catalog',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Account'),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.mail_outline_rounded,
                  label: 'Email',
                  value: user?.email ?? '-',
                ),
                Divider(height: 1, color: scheme.outline),
                _InfoRow(
                  icon: Icons.phone_iphone_rounded,
                  label: 'Mobile',
                  value: user?.mobile ?? '-',
                ),
                Divider(height: 1, color: scheme.outline),
                _InfoRow(
                  icon: Icons.link_rounded,
                  label: 'Account',
                  value: 'Peso Collector',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Appearance'),
          const SizedBox(height: 8),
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
          const SizedBox(height: 18),
          const SectionHeader(title: 'Session'),
          const SizedBox(height: 8),
          MenuRow(
            label: 'Log Out',
            icon: Icons.logout_rounded,
            destructive: true,
            on_tap: state.sign_out,
          ),
          const SizedBox(height: 22),
          Text(
            'Peso Stack 0.2.0. Read only. Your collection stays on this phone and your data stays in Peso Collector.',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  void _show_appearance(BuildContext context) {
    final state = AppScope.read(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.page_padding,
            0,
            AppTheme.page_padding,
            28,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Appearance'),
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
                onSelectionChanged: (value) =>
                    state.set_theme_mode(value.first),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 12),
          LabelText(label, style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(width: 12),
          Expanded(
            child: MarqueeText(
              value,
              text_align: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
