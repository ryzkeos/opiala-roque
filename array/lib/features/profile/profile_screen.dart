import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/widgets/marquee_text.dart';
import '../../core/data/models.dart';
import '../../core/storage/photo_store.dart';
import '../../core/data/place_repository.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import '../chat/chat_screen.dart';
import '../listing/my_listings_screen.dart';
import '../shop/pending_orders_screen.dart';
import 'meeting_point_screen.dart';
import 'settings_screen.dart';

class _ProfileData {
  const _ProfileData({
    required this.purchases,
    required this.stats,
    required this.listings,
    required this.place,
  });

  final List<OrderEntry> purchases;
  final ShopStats stats;
  final List<Listing> listings;
  final MyPlace? place;
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<_ProfileData> _load(BuildContext context) async {
    final state = AppScope.read(context);
    final uid = state.user_id;
    final purchases = await state.chats.purchases_for_buyer(uid);
    final stats = await state.listings.shop_stats(uid);
    final listings = await state.listings.by_seller(uid);
    final place = await state.places.mine(uid);
    return _ProfileData(
      purchases: purchases,
      stats: stats,
      listings: listings,
      place: place,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user!;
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
          _AvatarHeader(
              user_name: user.full_name, email: user.email, photo: user.avatar),
          const SizedBox(height: 18),
          DataLoader<_ProfileData>(
            load: () => _load(context),
            builder: (context, data) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _sections(context, data),
              );
            },
          ),
        ],
      ),
    );
  }

  List<Widget> _sections(BuildContext context, _ProfileData data) {
    final scheme = Theme.of(context).colorScheme;
    final stats = data.stats;
    final listed = data.listings
        .where((l) => l.status == ListingStatus.active)
        .take(2)
        .toList();
    final recent = data.purchases.take(3).toList();
    final place = data.place;
    return [
      const SectionHeader(title: 'Meeting Point'),
      const SizedBox(height: 8),
      AppCard(
        on_tap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => MeetingPointScreen(place: place)),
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
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: StatTile(
              value: '${stats.collected}',
              label: 'Collected',
              on_tap: () => AppScope.read(context).go_to_tab(1),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              value: '${stats.active}',
              label: 'Listed',
              on_tap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AllListingsScreen(
                    status: ListingStatus.active,
                    title: 'Listed Items',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              value: '${stats.sold}',
              label: 'Sold',
              highlight: true,
              on_tap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AllListingsScreen(
                    status: ListingStatus.sold,
                    title: 'Sold Items',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      if (stats.pending_orders > 0) ...[
        const SizedBox(height: 14),
        AppCard(
          color: scheme.secondaryContainer,
          border_color: AppColors.accent.withAlpha(140),
          on_tap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const PendingOrdersScreen()),
          ),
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
                  '${stats.pending_orders} New ${stats.pending_orders == 1 ? 'Buyer' : 'Buyers'} Availed Your Items',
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
        title: 'On the Market',
        action_label: stats.active > 2 ? 'See All' : null,
        on_action: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const AllListingsScreen(
              status: ListingStatus.active,
              title: 'Listed Items',
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      if (listed.isEmpty)
        const EmptyState(
          icon: Icons.storefront_outlined,
          title: 'Nothing Listed',
          message:
              'Your items are private. Open one in your collection to list it for sale or swap.',
        )
      else
        for (final listing in listed) ...[
          ListingRow(listing: listing),
          const SizedBox(height: 12),
        ],
      const SizedBox(height: 10),
      SectionHeader(
        title: 'My Purchases',
        action_label: data.purchases.length > 3 ? 'See All' : null,
        on_action: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PurchasesScreen()),
        ),
      ),
      const SizedBox(height: 8),
      if (recent.isEmpty)
        const EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'No Purchases Yet',
          message: 'Items you avail appear here with their payment status.',
        )
      else
        for (final purchase in recent) ...[
          PurchaseRow(purchase: purchase),
          const SizedBox(height: 12),
        ],
    ];
  }
}

class PurchasesScreen extends StatelessWidget {
  const PurchasesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Purchases')),
      body: DataLoader<List<OrderEntry>>(
        load: () {
          final state = AppScope.read(context);
          return state.chats.purchases_for_buyer(state.user_id);
        },
        builder: (context, purchases) {
          if (purchases.isEmpty) {
            return const Center(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No Purchases Yet',
                message:
                    'Items you avail appear here with their payment status.',
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              4,
              AppTheme.page_padding,
              28,
            ),
            children: [
              for (final purchase in purchases) ...[
                PurchaseRow(purchase: purchase),
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }
}

class PurchaseRow extends StatelessWidget {
  const PurchaseRow({super.key, required this.purchase});

  final OrderEntry purchase;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(12),
      on_tap: purchase.thread_id == null
          ? null
          : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChatScreen(thread_id: purchase.thread_id!),
                ),
              ),
      child: Row(
        children: [
          PhotoBox(
            color: AppColors.for_denomination(purchase.denomination),
            width: 56,
            height: 56,
            radius: 12,
            photo: purchase.photo,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  title_case(purchase.label),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                MarqueeText(
                  format_price(purchase.price),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                LabelText(
                  'Seller: ${short_name(purchase.person_name)}',
                  style:
                      TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          StatusChip(
              label: _label(purchase.status), tone: _tone(purchase.status)),
        ],
      ),
    );
  }

  String _label(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 'To Pay';
      case OrderStatus.paid:
        return 'Paid';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  ChipTone _tone(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return ChipTone.warning;
      case OrderStatus.paid:
        return ChipTone.info;
      case OrderStatus.completed:
        return ChipTone.success;
      case OrderStatus.cancelled:
        return ChipTone.neutral;
    }
  }
}

class _AvatarHeader extends StatefulWidget {
  const _AvatarHeader({
    required this.user_name,
    required this.email,
    required this.photo,
  });

  final String user_name;
  final String email;
  final String? photo;

  @override
  State<_AvatarHeader> createState() => _AvatarHeaderState();
}

class _AvatarHeaderState extends State<_AvatarHeader> {
  bool _busy = false;

  Future<void> _edit_avatar() async {
    if (_busy) return;
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a Photo'),
              onTap: () => Navigator.of(sheet).pop('camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.of(sheet).pop('gallery'),
            ),
            if (widget.photo != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Remove Photo'),
                onTap: () => Navigator.of(sheet).pop('remove'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    setState(() => _busy = true);
    try {
      if (action == 'remove') {
        await state.set_avatar(null);
      } else {
        final picked = await ImagePicker().pickImage(
          source: action == 'camera' ? ImageSource.camera : ImageSource.gallery,
          maxWidth: 1600,
          imageQuality: 85,
        );
        if (picked == null) return;
        final name = await PhotoStore.save(picked.path);
        await state.set_avatar(name);
      }
      if (mounted) {
        messenger.showSnackBar(const SnackBar(content: Text('Photo updated.')));
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Could not update the photo.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove_photo() async {
    final state = AppScope.read(context);
    await state.set_avatar(null);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final photo = widget.photo;
    return Center(
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              UserAvatar(
                name: widget.user_name,
                size: 96,
                photo: photo,
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Tooltip(
                  message: 'Edit Photo',
                  child: InkWell(
                    onTap: _busy ? null : _edit_avatar,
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
                      child: _busy
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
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
            widget.user_name,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
            text_align: TextAlign.center,
          ),
          const SizedBox(height: 2),
          MarqueeText(
            widget.email,
            style: TextStyle(color: scheme.onSurfaceVariant),
            text_align: TextAlign.center,
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: _busy ? null : _edit_avatar,
            icon: const Icon(Icons.photo_camera_outlined, size: 18),
            label: LabelText(photo == null ? 'Upload Photo' : 'Change Photo'),
          ),
          if (photo != null)
            TextButton.icon(
              onPressed: _busy ? null : _remove_photo,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const LabelText('Remove Photo'),
              style: TextButton.styleFrom(foregroundColor: scheme.error),
            ),
        ],
      ),
    );
  }
}
