import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/format/line_labels.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import 'settings_screen.dart';

class _ProfileData {
  const _ProfileData({required this.lines, required this.selling});

  final List<MyLine> lines;
  final List<OwnerLine> selling;
}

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
      return await state.client.avatar_path(state.token, user.id, user.avatar);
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
          content: Text('Open Peso Collector to edit your photo.'),
        ),
      );
    }
  }

  Future<_ProfileData> _load() async {
    final state = AppScope.read(context);
    final lines = await state.run((token) => state.client.my_lines(token));
    final selling = await state.run((token) => state.client.owner_lines(token));
    return _ProfileData(lines: lines, selling: selling);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: AsyncView<_ProfileData>(
        reload_key: state.refresh_tick,
        load: (_) => _load(),
        builder: (context, data, refresh) => RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              4,
              AppTheme.page_padding,
              28,
            ),
            children: [
              FutureBuilder<String?>(
                future: _avatar,
                builder: (context, snapshot) => _AvatarHeader(
                  user_name: user?.full_name ?? '',
                  email: user?.email ?? '',
                  photo: snapshot.data,
                  has_photo: user?.has_avatar == true,
                  on_edit: _open_collector,
                ),
              ),
              const SizedBox(height: 18),
              ..._sections(context, data),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _sections(BuildContext context, _ProfileData data) {
    final scheme = Theme.of(context).colorScheme;
    final state = AppScope.read(context);
    final in_line = data.lines
        .where((l) => l.entry.status.is_live)
        .length;
    final availed = data.lines
        .where((l) => l.entry.status == EntryStatus.availed)
        .length;
    final selling = data.selling.length;
    final has_turn = data.lines
        .where((l) => l.entry.status == EntryStatus.turn)
        .length;
    final recent = data.lines.take(3).toList();
    return [
      Row(
        children: [
          Expanded(
            child: StatTile(
              value: '$in_line',
              label: 'In Line',
              on_tap: () => state.go_to_tab(1),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              value: '$selling',
              label: 'Selling',
              on_tap: () => state.go_to_tab(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              value: '$availed',
              label: 'Availed',
              highlight: true,
              on_tap: () => state.go_to_tab(1),
            ),
          ),
        ],
      ),
      if (has_turn > 0) ...[
        const SizedBox(height: 14),
        AppCard(
          color: scheme.secondaryContainer,
          border_color: AppColors.accent.withAlpha(140),
          on_tap: () => state.go_to_tab(1),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent,
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: AppColors.ink,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MarqueeText(
                  has_turn == 1
                      ? "It's Your Turn on 1 Item"
                      : "It's Your Turn on $has_turn Items",
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              LabelText(
                'View >',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 18),
      SectionHeader(
        title: 'My Lines',
        action_label: data.lines.length > 3 ? 'See All' : null,
        on_action: () => state.go_to_tab(1),
      ),
      const SizedBox(height: 8),
      if (recent.isEmpty)
        const EmptyState(
          icon: Icons.groups_2_outlined,
          title: 'No Lines Yet',
          message: 'Lines you join from the market appear here.',
        )
      else
        for (final line in recent) ...[
          _LineRow(line: line),
          const SizedBox(height: 12),
        ],
    ];
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({required this.line});

  final MyLine line;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = line.item;
    final status = line.entry.status;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  '${title_case(item.denomination)} ${item.year}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                MarqueeText(
                  format_price(item.price),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                LabelText(
                  'Seller: ${short_name(item.owner_name)}',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          StatusChip(
            label: status_label(status),
            tone: status == EntryStatus.turn
                ? ChipTone.success
                : status == EntryStatus.availed
                ? ChipTone.info
                : ChipTone.warning,
          ),
        ],
      ),
    );
  }
}

class _AvatarHeader extends StatelessWidget {
  const _AvatarHeader({
    required this.user_name,
    required this.email,
    required this.photo,
    required this.has_photo,
    required this.on_edit,
  });

  final String user_name;
  final String email;
  final String? photo;
  final bool has_photo;
  final VoidCallback on_edit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              UserAvatar(name: user_name, size: 96, photo: photo),
              Positioned(
                right: 0,
                bottom: 0,
                child: Tooltip(
                  message: 'Edit Photo',
                  child: InkWell(
                    onTap: on_edit,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.primary,
                        border: Border.all(color: scheme.surface, width: 2),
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
            user_name,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
            text_align: TextAlign.center,
          ),
          const SizedBox(height: 2),
          MarqueeText(
            email,
            style: TextStyle(color: scheme.onSurfaceVariant),
            text_align: TextAlign.center,
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: on_edit,
            icon: const Icon(Icons.photo_camera_outlined, size: 18),
            label: LabelText(has_photo ? 'Change Photo' : 'Upload Photo'),
          ),
        ],
      ),
    );
  }
}
