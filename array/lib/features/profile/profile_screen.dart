import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import '../chat/chat_screen.dart';
import '../listing/item_buyers_screen.dart';
import '../listing/post_item_screen.dart';
import '../shop/my_shop_screen.dart';
import 'edit_profile_screen.dart';
import 'wishlist_screen.dart';

class _ProfileData {
  const _ProfileData({
    required this.purchases,
    required this.wishlist,
    required this.chats,
    required this.stats,
    required this.listings,
  });

  final List<OrderEntry> purchases;
  final int wishlist;
  final int chats;
  final ShopStats stats;
  final List<Listing> listings;
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<_ProfileData> _load(BuildContext context) async {
    final state = AppScope.read(context);
    final uid = state.user_id;
    final purchases = await state.chats.purchases_for_buyer(uid);
    final wishlist = await state.listings.saved_count(uid);
    final chats = await state.chats.thread_count(uid);
    final stats = await state.listings.shop_stats(uid);
    final listings = await state.listings.by_seller(uid);
    return _ProfileData(
      purchases: purchases,
      wishlist: wishlist,
      chats: chats,
      stats: stats,
      listings: listings,
    );
  }

  void _open_settings(BuildContext context) {
    final state = AppScope.read(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet_context) {
        return ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                        icon: Icon(Icons.brightness_auto_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: {state.theme_mode},
                    onSelectionChanged: (selection) =>
                        state.set_theme_mode(selection.first),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Peso Collector 0.2.1. All data stays on this phone.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final seller = state.is_seller;
    final user = state.user!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => _open_settings(context),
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
          Row(
            children: [
              UserAvatar(name: user.full_name, size: 84),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.full_name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    StatusChip(
                      label: seller ? 'Seller' : 'Buyer',
                      tone: seller ? ChipTone.success : ChipTone.info,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SegmentedButton<UserRole>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: UserRole.buyer, label: Text('Buyer')),
              ButtonSegment(value: UserRole.seller, label: Text('Seller')),
            ],
            selected: {user.role ?? UserRole.buyer},
            onSelectionChanged: (selection) => state.set_role(selection.first),
            style: SegmentedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              selectedBackgroundColor: scheme.primary,
              selectedForegroundColor: scheme.onPrimary,
              textStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(height: 14),
          DataLoader<_ProfileData>(
            load: () => _load(context),
            reload_key: seller,
            builder: (context, data) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: seller
                    ? _seller_section(context, data)
                    : _buyer_section(context, data),
              );
            },
          ),
          const SizedBox(height: 14),
          if (!seller) ...[
            _menu_row(
              context,
              'Wishlist',
              Icons.favorite_border_rounded,
              on_tap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WishlistScreen()),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (seller) ...[
            _menu_row(
              context,
              'My purchases',
              Icons.receipt_long_outlined,
              on_tap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PurchasesScreen()),
              ),
            ),
            const SizedBox(height: 10),
          ],
          _menu_row(
            context,
            'Edit profile',
            Icons.person_outline_rounded,
            on_tap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EditProfileScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _menu_row(
            context,
            'Log out',
            Icons.logout_rounded,
            destructive: true,
            on_tap: state.sign_out,
          ),
        ],
      ),
    );
  }

  List<Widget> _seller_section(BuildContext context, _ProfileData data) {
    final preview = data.listings
        .where((l) => l.status == ListingStatus.active)
        .take(2)
        .toList();
    return [
      Row(
        children: [
          Expanded(
            child: StatTile(
              value: '${data.stats.active}',
              label: 'Listings',
              on_tap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AllListingsScreen(
                    status: ListingStatus.active,
                    title: 'Active listings',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              value: '${data.stats.sold}',
              label: 'Sold',
              on_tap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AllListingsScreen(
                    status: ListingStatus.sold,
                    title: 'Sold items',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              value: '${data.purchases.length}',
              label: 'Bought',
              highlight: true,
              on_tap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PurchasesScreen()),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      SectionHeader(
        title: 'My listings (Seller)',
        action_label: '+ Post item',
        on_action: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PostItemScreen()),
        ),
      ),
      const SizedBox(height: 8),
      if (preview.isEmpty)
        const EmptyState(
          icon: Icons.storefront_outlined,
          title: 'No active listings',
          message: 'Post an item to start selling.',
        )
      else
        for (final listing in preview) ...[
          _seller_listing_row(context, listing),
          const SizedBox(height: 12),
        ],
    ];
  }

  Widget _seller_listing_row(BuildContext context, Listing listing) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          PhotoBox(
            color: AppColors.for_denomination(listing.denomination),
            width: 56,
            height: 56,
            radius: 12,
            photo: listing.front_photo,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${listing.denomination} - ${listing.year}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  format_php(listing.price),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ItemBuyersScreen(listing_id: listing.id),
              ),
            ),
            child: Text(
              'View ${listing.buyer_count} ${listing.buyer_count == 1 ? 'buyer' : 'buyers'}',
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buyer_section(BuildContext context, _ProfileData data) {
    final preview = data.purchases.take(3).toList();
    return [
      Row(
        children: [
          Expanded(
            child: StatTile(
              value: '${data.purchases.length}',
              label: 'Purchases',
              on_tap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PurchasesScreen()),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              value: '${data.wishlist}',
              label: 'Wishlist',
              on_tap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WishlistScreen()),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              value: '${data.chats}',
              label: 'Chats',
              highlight: true,
              on_tap: () => AppScope.read(context).go_to_tab(2),
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      SectionHeader(
        title: 'My purchases',
        action_label: data.purchases.length > 3 ? 'See all' : null,
        on_action: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PurchasesScreen()),
        ),
      ),
      const SizedBox(height: 8),
      if (preview.isEmpty)
        const EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'No purchases yet',
          message: 'Items you avail appear here with their payment status.',
        )
      else
        for (final purchase in preview) ...[
          PurchaseRow(purchase: purchase),
          const SizedBox(height: 12),
        ],
    ];
  }

  Widget _menu_row(
    BuildContext context,
    String label,
    IconData icon, {
    VoidCallback? on_tap,
    bool destructive = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      on_tap: on_tap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Icon(icon, color: destructive ? scheme.error : scheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: destructive ? scheme.error : scheme.onSurface,
              ),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}

class PurchasesScreen extends StatelessWidget {
  const PurchasesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My purchases')),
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
                title: 'No purchases yet',
                message: 'Items you avail appear here with their payment status.',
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
                Text(
                  purchase.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  format_php(purchase.price),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Seller: ${short_name(purchase.person_name)}',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          StatusChip(label: _label(purchase.status), tone: _tone(purchase.status)),
        ],
      ),
    );
  }

  String _label(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 'To pay';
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
