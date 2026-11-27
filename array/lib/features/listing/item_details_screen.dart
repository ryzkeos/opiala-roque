import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/errors/app_exception.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/reserved_chip.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import '../chat/chat_screen.dart';
import 'my_listing_screen.dart';
import 'seller_listings_screen.dart';

class _ItemData {
  const _ItemData(this.listing, this.saved);

  final Listing? listing;
  final bool saved;
}

class ItemDetailsScreen extends StatefulWidget {
  const ItemDetailsScreen({super.key, required this.listing_id});

  final int listing_id;

  @override
  State<ItemDetailsScreen> createState() => _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends State<ItemDetailsScreen> {
  bool _show_back = false;
  bool _counted = false;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_counted) {
      _counted = true;
      final state = AppScope.read(context);
      state.listings.add_view(widget.listing_id, state.user_id);
    }
  }

  Future<_ItemData> _load() async {
    final state = AppScope.read(context);
    final listing = await state.listings.get(widget.listing_id);
    final saved = await state.listings.is_saved(
      state.user_id,
      widget.listing_id,
    );
    return _ItemData(listing, saved);
  }

  Future<void> _chat_seller() async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      final thread_id = await state.chats.ensure_thread(
        listing_id: widget.listing_id,
        buyer_id: state.user_id,
      );
      await navigator.push(
        MaterialPageRoute(builder: (_) => ChatScreen(thread_id: thread_id)),
      );
    } on AppException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _buy_now(Listing listing) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog_context) => AlertDialog(
        title: const Text('Avail this item?'),
        content: Text(
          '${listing.denomination} - ${listing.year} for ${format_php(listing.price)}. '
          'The seller is notified and you arrange payment in chat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog_context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            onPressed: () => Navigator.of(dialog_context).pop(true),
            child: const Text('Avail'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      final thread_id = await state.chats.avail(
        listing_id: listing.id,
        buyer_id: state.user_id,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text('Availed. ${short_name(listing.seller_name)} is notified.'),
        ),
      );
      await navigator.push(
        MaterialPageRoute(builder: (_) => ChatScreen(thread_id: thread_id)),
      );
    } on AppException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DataLoader<_ItemData>(
      load: _load,
      builder: (context, data) {
        final listing = data.listing;
        if (listing == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Item details')),
            body: const Center(
              child: EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'Listing not available',
                message: 'The seller removed this item.',
              ),
            ),
          );
        }
        final state = AppScope.read(context);
        final own = listing.seller_id == state.user_id;
        final reserved_other = listing.reserved_for_other(state.user_id);
        final mine = listing.reserved_by == state.user_id;
        final available =
            listing.status == ListingStatus.active && !reserved_other;
        final color = AppColors.for_denomination(listing.denomination);
        final photo = _show_back ? listing.back_photo : listing.front_photo;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Item details'),
            actions: [
              if (!own)
                IconButton(
                  tooltip: data.saved ? 'Remove from wishlist' : 'Save',
                  onPressed: () =>
                      state.listings.toggle_saved(state.user_id, listing.id),
                  icon: Icon(
                    data.saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: data.saved ? AppColors.accent : null,
                  ),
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
              PhotoBox(
                color: color,
                width: double.infinity,
                height: 200,
                radius: 18,
                glyph_size: 72,
                label: photo == null ? (_show_back ? 'No back photo' : 'No photo') : null,
                photo: photo,
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('Front'),
                    selected: !_show_back,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _show_back = false),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Back'),
                    selected: _show_back,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _show_back = true),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                listing.headline,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                format_php(listing.price),
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  if (listing.is_rare)
                    const StatusChip(
                      label: 'Rare / Unique',
                      tone: ChipTone.accent,
                    ),
                  if (listing.status == ListingStatus.sold)
                    const StatusChip(label: 'Sold', tone: ChipTone.info),
                  ReservedChip(listing: listing),
                ],
              ),
              if (reserved_other && listing.status == ListingStatus.active) ...[
                const SizedBox(height: 12),
                AppCard(
                  color: scheme.secondaryContainer,
                  child: Row(
                    children: [
                      Icon(Icons.lock_outline_rounded, color: scheme.primary),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Reserved by another buyer. It opens again if that order is cancelled.',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _details_table(listing),
              if (listing.notes.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Seller notes: ${listing.notes}',
                  style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
                ),
              ],
              const SizedBox(height: 14),
              AppCard(
                on_tap: own
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SellerListingsScreen(
                            seller_id: listing.seller_id,
                            seller_name: listing.seller_name,
                          ),
                        ),
                      ),
                child: Row(
                  children: [
                    UserAvatar(name: listing.seller_name, size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            short_name(listing.seller_name),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${listing.seller_sales} ${listing.seller_sales == 1 ? 'sale' : 'sales'}',
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!own)
                      Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (own)
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MyListingScreen(listing_id: listing.id),
                    ),
                  ),
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('This is your listing - manage'),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: (_busy || reserved_other) ? null : _chat_seller,
                        icon: const Icon(Icons.chat_bubble_outline_rounded),
                        label: const Text('Chat seller'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: (_busy || !available)
                            ? null
                            : (mine ? _chat_seller : () => _buy_now(listing)),
                        icon: Icon(
                          mine
                              ? Icons.receipt_long_outlined
                              : Icons.shopping_cart_outlined,
                        ),
                        label: Text(
                          mine
                              ? 'View order'
                              : (listing.status == ListingStatus.sold
                                    ? 'Sold'
                                    : (reserved_other ? 'Reserved' : 'Buy now')),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _details_table(Listing listing) {
    final scheme = Theme.of(context).colorScheme;
    final rows = <MapEntry<String, String>>[
      MapEntry('Denomination', listing.denomination),
      MapEntry('Year released', '${listing.year}'),
      MapEntry('Series', listing.series),
      MapEntry('Condition', listing.condition),
      if (listing.serial.isNotEmpty) MapEntry('Serial no.', listing.serial),
      MapEntry('Array slot', '[${listing.slot_index}]'),
    ];
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius_card),
        border: Border.all(color: scheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              color: i.isOdd ? scheme.surfaceContainerHighest : scheme.surface,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Text(
                    rows[i].key,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const Spacer(),
                  Text(
                    rows[i].value,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
