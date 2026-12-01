import 'package:flutter/material.dart';

import '../../core/geo/geo.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/seller_row.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/user_avatar.dart';
import 'place_picker_screen.dart';
import 'settings_screen.dart';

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
      return await state.client.avatar_path(
        state.token ?? '',
        user.id,
        user.avatar,
      );
    } catch (_) {
      return null;
    }
  }

  void _open_place() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PlacePickerScreen()));
  }

  Widget _header(AppState state, ColorScheme scheme) {
    final user = state.user!;
    return FutureBuilder<String?>(
      future: _avatar,
      builder: (context, snapshot) {
        return Center(
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  UserAvatar(
                    name: user.full_name,
                    size: 96,
                    photo: snapshot.data,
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
                user.full_name,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final place = state.my_place;
    final ordered = state.sellers_by_distance();
    final items = ordered.fold<int>(0, (sum, s) => sum + s.item_count);
    final roads = state.roads;
    String nearest = '-';
    if (ordered.isNotEmpty) {
      final top = ordered.first;
      final meters = state.road_ranks[top.owner_id]?.meters ??
          state.straight_to(top);
      if (meters != null) nearest = format_distance(meters);
    }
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          28,
        ),
        children: [
          if (state.user != null) _header(state, scheme),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Meeting Point'),
          const SizedBox(height: 8),
          AppCard(
            on_tap: _open_place,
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
                        : (place.label.isEmpty
                              ? 'Meeting Point Set'
                              : place.label),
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
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: '${ordered.length}',
                  label: 'Sellers',
                  on_tap: () => state.go_to_tab(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: StatTile(value: '$items', label: 'Items')),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: nearest,
                  label: 'Nearest',
                  highlight: true,
                  on_tap: () => state.go_to_tab(1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Closest Sellers',
            action_label: ordered.length > 2 ? 'See All' : null,
            on_action: () => state.go_to_tab(2),
          ),
          const SizedBox(height: 8),
          if (ordered.isEmpty)
            const EmptyState(
              icon: Icons.storefront_outlined,
              title: 'No Sellers Yet',
              message:
                  'Sellers appear here after they set a meeting point and list an item.',
            )
          else
            for (final seller in ordered.take(2)) ...[
              SellerRow(seller: seller),
              const SizedBox(height: 12),
            ],
          const SizedBox(height: 10),
          const SectionHeader(title: 'Road Network'),
          const SizedBox(height: 8),
          AppCard(
            child: Row(
              children: [
                Icon(Icons.route_rounded, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LabelText(
                        roads == null ? 'Online Roads' : 'Local Road Map',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      LabelText(
                        roads == null
                            ? (state.roads_loaded
                                  ? 'No Local Map Bundled'
                                  : 'Loading')
                            : '${roads.node_count} Junctions - ${roads.edge_count} Segments',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
