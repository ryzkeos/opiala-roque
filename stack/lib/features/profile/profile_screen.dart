import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/user_avatar.dart';
import '../catalog/catalog_card.dart';
import '../catalog/catalog_stats.dart';
import '../catalog/old_money_catalog.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<String?>? _avatar;
  String? _avatar_key;
  Future<Collector?>? _shelf;
  int? _shelf_user;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = AppScope.of(context).user;
    final key = user == null || !user.has_avatar
        ? ''
        : '${user.id}_${user.avatar}';
    if (key != _avatar_key) {
      _avatar_key = key;
      _avatar = _load_avatar();
    }
    if (user?.id != _shelf_user) {
      _shelf_user = user?.id;
      _shelf = _load_shelf();
    }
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

  Future<Collector?> _load_shelf() async {
    final state = AppScope.read(context);
    final user = state.user;
    if (user == null) return null;
    try {
      final collection = await state.repository.collection(user.id, false);
      return collection.collector;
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

  void _show_catalog(AppState state, [String? id]) {
    if (id != null) state.catalog.go_to(id);
    state.go_to_tab(0);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    final scheme = Theme.of(context).colorScheme;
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
      body: ListenableBuilder(
        listenable: Listenable.merge([state.collected, state.catalog]),
        builder: (context, _) {
          final ids = state.collected.ids;
          final facts = catalog_facts(Catalog.root, ids);
          final targets = next_to_find(ids, limit: 2);
          final open_pages = state.catalog.back_trail
              .where((entry) => entry.id != Catalog.root_id)
              .take(3)
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              4,
              AppTheme.page_padding,
              28,
            ),
            children: [
              _header(context, user),
              const SizedBox(height: 18),
              const SectionHeader(title: 'Old Money Catalog'),
              const SizedBox(height: 8),
              AppCard(
                on_tap: () => _show_catalog(state),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.account_balance_rounded,
                            color: scheme.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LabelText(
                            '${facts.collected} of ${facts.total} Pieces Collected',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: state.collected.ready ? facts.progress : 0,
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    LabelText(
                      '${(facts.progress * 100).round()}% of the old money catalog',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              FutureBuilder<Collector?>(
                future: _shelf,
                builder: (context, snapshot) {
                  final shelf = snapshot.data;
                  final waiting =
                      snapshot.connectionState != ConnectionState.done;
                  String show(int? value) =>
                      value != null ? '$value' : (waiting ? '...' : '-');
                  return Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          value: show(shelf?.collected),
                          label: 'Collected',
                          on_tap: () => _show_catalog(state),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatTile(
                          value: show(shelf?.listed),
                          label: 'Listed',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatTile(
                          value: show(shelf?.sold),
                          label: 'Sold',
                          highlight: true,
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (facts.hard_left > 0) ...[
                const SizedBox(height: 14),
                AppCard(
                  color: scheme.secondaryContainer,
                  border_color: AppColors.accent.withAlpha(140),
                  on_tap: () => _show_catalog(state),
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
                          Icons.workspace_premium_rounded,
                          color: AppColors.ink,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MarqueeText(
                          '${facts.hard_left} Hard ${facts.hard_left == 1 ? 'Piece' : 'Pieces'} Left To Find',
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
                title: 'Next To Find',
                action_label: facts.hard_left > 2 ? 'See All' : null,
                on_action: () => _show_catalog(state),
              ),
              const SizedBox(height: 8),
              if (targets.isEmpty)
                const EmptyState(
                  icon: Icons.emoji_events_outlined,
                  title: 'Nothing Hard Left',
                  message: 'Every rare and very rare piece is collected.',
                )
              else
                for (final target in targets) ...[
                  CatalogCard(
                    node: target,
                    ids: ids,
                    on_open: () => _show_catalog(state, target.id),
                    on_toggle: () => state.collected.toggle(target.id),
                  ),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 10),
              SectionHeader(
                title: 'Open Pages',
                action_label: state.catalog.depth > 4 ? 'See All' : null,
                on_action: () => _show_catalog(state),
              ),
              const SizedBox(height: 8),
              if (open_pages.isEmpty)
                const EmptyState(
                  icon: Icons.layers_outlined,
                  title: 'No Pages Open',
                  message:
                      'Pages you open in the catalog stack up here, newest on top.',
                )
              else
                for (final page in open_pages) ...[
                  _OpenPageRow(
                    node: page,
                    on_tap: () => _show_catalog(state, page.id),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, AppUser? user) {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<String?>(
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
                user?.full_name ?? '-',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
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
                onPressed: _open_collector,
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: LabelText(
                  user?.has_avatar == true ? 'Change Photo' : 'Upload Photo',
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OpenPageRow extends StatelessWidget {
  const _OpenPageRow({required this.node, required this.on_tap});

  final CatalogNode node;
  final VoidCallback on_tap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final level = node.depth < Catalog.level_names.length
        ? Catalog.level_names[node.depth]
        : 'Item';
    return AppCard(
      on_tap: on_tap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(node.icon, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  node.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                LabelText(
                  trail_text(node),
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          LabelText(
            level,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
