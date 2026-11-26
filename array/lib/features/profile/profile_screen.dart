import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import '../listing/item_buyers_screen.dart';
import '../listing/post_item_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final seller = state.is_seller;
    final name = seller ? 'Juan Dela Cruz' : 'Liza Mendoza';
    final email = seller ? 'juan@email.com' : 'liza@email.com';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.settings_outlined)),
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
              UserAvatar(name: name, size: 84),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Text(email, style: TextStyle(color: scheme.onSurfaceVariant)),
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
            selected: {state.role},
            onSelectionChanged: (selection) => state.set_role(selection.first),
            style: SegmentedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              selectedBackgroundColor: scheme.primary,
              selectedForegroundColor: scheme.onPrimary,
              textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ),
          const SizedBox(height: 14),
          if (seller) ..._seller_section(context, state) else ..._buyer_section(context, state),
          const SizedBox(height: 14),
          if (!seller) ...[
            _menu_row(context, 'Wishlist', Icons.favorite_border_rounded),
            const SizedBox(height: 10),
            _menu_row(context, 'Saved sellers', Icons.bookmark_border_rounded),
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
          _menu_row(context, 'Edit profile', Icons.person_outline_rounded),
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

  List<Widget> _seller_section(BuildContext context, AppState state) {
    final shop = state.shop;
    final preview = shop.where((l) => l.status == ListingStatus.active).take(2).toList();
    return [
      Row(
        children: [
          Expanded(child: StatTile(value: '${state.active_count}', label: 'Listings')),
          const SizedBox(width: 10),
          Expanded(child: StatTile(value: '${state.sold_count}', label: 'Sold')),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              value: '${MockData.purchases.length}',
              label: 'Bought',
              highlight: true,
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
      for (final listing in preview) ...[
        _seller_listing_row(context, listing),
        const SizedBox(height: 12),
      ],
    ];
  }

  Widget _seller_listing_row(BuildContext context, Listing listing) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.for_denomination(listing.denomination);
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          PhotoBox(color: color, width: 56, height: 56, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${listing.denomination} - ${listing.year} ${listing.series.split(' ').first}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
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
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ItemBuyersScreen(listing: listing)),
            ),
            child: Text(
              'View ${listing.buyer_count} ${listing.buyer_count == 1 ? 'buyer' : 'buyers'}',
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buyer_section(BuildContext context, AppState state) {
    return [
      Row(
        children: [
          Expanded(
            child: StatTile(value: '${MockData.purchases.length}', label: 'Purchases'),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(value: '${state.wishlist_count + 8}', label: 'Wishlist'),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: StatTile(value: '5', label: 'Chats', highlight: true),
          ),
        ],
      ),
      const SizedBox(height: 18),
      SectionHeader(
        title: 'My purchases',
        action_label: 'See all',
        on_action: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PurchasesScreen()),
        ),
      ),
      const SizedBox(height: 8),
      for (final purchase in MockData.purchases) ...[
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
    final color = destructive ? scheme.error : scheme.onSurface;
    return AppCard(
      on_tap: on_tap ?? () {},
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
                color: color,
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          28,
        ),
        children: [
          for (final purchase in MockData.purchases) ...[
            PurchaseRow(purchase: purchase),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class PurchaseRow extends StatelessWidget {
  const PurchaseRow({super.key, required this.purchase});

  final PurchaseEntry purchase;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final denomination = purchase.label.split(' - ').first;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          PhotoBox(
            color: AppColors.for_denomination(denomination),
            width: 56,
            height: 56,
            radius: 12,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  purchase.label,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  format_php(purchase.price),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
          StatusChip(
            label: _label(purchase.status),
            tone: _tone(purchase.status),
          ),
        ],
      ),
    );
  }

  String _label(PurchaseStatus status) {
    switch (status) {
      case PurchaseStatus.to_pay:
        return 'To pay';
      case PurchaseStatus.shipped:
        return 'Shipped';
      case PurchaseStatus.completed:
        return 'Completed';
    }
  }

  ChipTone _tone(PurchaseStatus status) {
    switch (status) {
      case PurchaseStatus.to_pay:
        return ChipTone.warning;
      case PurchaseStatus.shipped:
        return ChipTone.info;
      case PurchaseStatus.completed:
        return ChipTone.success;
    }
  }
}
