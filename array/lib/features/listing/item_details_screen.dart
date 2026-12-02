import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/errors/app_exception.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chip_row.dart';
import '../../core/widgets/details_table.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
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
  const _ItemData(this.listing, this.saved, this.block);

  final Listing? listing;
  final bool saved;
  final String? block;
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
    final block = listing == null
        ? null
        : await state.listings.avail_block_for(state.user_id, listing);
    return _ItemData(listing, saved, block);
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
        title: Text(listing.is_swap ? 'Request This Swap?' : 'Avail This Item?'),
        content: Text(
          listing.is_swap
              ? '${title_case(listing.denomination)} - ${listing.year}. The owner is notified. Offer what you want to swap in chat.'
              : '${title_case(listing.denomination)} - ${listing.year} for ${listing.price_text}. The seller is notified and you arrange payment in chat.',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog_context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            onPressed: () => Navigator.of(dialog_context).pop(true),
            child: Text(listing.is_swap ? 'Send Request' : 'Avail'),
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
          content: Text(
            listing.is_swap
                ? 'Swap requested. ${short_name(listing.seller_name)} is notified.'
                : 'Availed. ${short_name(listing.seller_name)} is notified.',
          ),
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
            appBar: AppBar(title: const Text('Item Details')),
            body: const Center(
              child: EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'Listing Not Available',
                message: 'The seller removed this item.',
              ),
            ),
          );
        }
        final state = AppScope.read(context);
        final own = listing.seller_id == state.user_id;
        final reserved_other = listing.reserved_for_other(state.user_id);
        final mine = listing.reserved_by == state.user_id;
        final cell_blocked = data.block != null && !mine && !own;
        final available =
            listing.status == ListingStatus.active &&
            !reserved_other &&
            !cell_blocked;
        final color = AppColors.for_denomination(listing.denomination);
        final photo = _show_back ? listing.back_photo : listing.front_photo;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Item Details'),
            actions: [
              if (!own)
                IconButton(
                  tooltip: data.saved ? 'Remove from Wishlist' : 'Save',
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
                label: photo == null ? (_show_back ? 'No Back Photo' : 'No Photo') : null,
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
              MarqueeText(
                listing.headline,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              MarqueeText(
                listing.price_text,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 10),
              ChipRow(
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
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (cell_blocked && listing.status == ListingStatus.active) ...[
                const SizedBox(height: 12),
                AppCard(
                  color: scheme.secondaryContainer,
                  child: Row(
                    children: [
                      Icon(Icons.block_rounded, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          data.block!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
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
                  'Owner Notes: ${listing.notes}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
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
                    UserAvatar(
                      name: listing.seller_name,
                      size: 46,
                      photo: listing.seller_avatar,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MarqueeText(
                            short_name(listing.seller_name),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          LabelText(
                            '${listing.seller_sales} ${listing.seller_sales == 1 ? 'Sale' : 'Sales'}',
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
                  label: const LabelText('Manage Item'),
                )
              else ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
                  onPressed: (_busy || !available)
                      ? null
                      : (mine ? _chat_seller : () => _buy_now(listing)),
                  icon: Icon(_action_icon(listing, mine)),
                  label: LabelText(
                    _action_label(listing, mine, reserved_other, cell_blocked),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: (_busy || reserved_other) ? null : _chat_seller,
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: const LabelText('Chat Owner'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  IconData _action_icon(Listing listing, bool mine) {
    if (mine) return Icons.receipt_long_outlined;
    return listing.is_swap
        ? Icons.swap_horiz_rounded
        : Icons.shopping_cart_outlined;
  }

  String _action_label(
    Listing listing,
    bool mine,
    bool reserved_other,
    bool cell_blocked,
  ) {
    if (mine) return listing.is_swap ? 'View Swap Request' : 'View Order';
    if (listing.status == ListingStatus.sold) {
      return listing.is_swap ? 'Swapped' : 'Sold';
    }
    if (reserved_other) return 'Reserved';
    if (cell_blocked) return 'Not Available';
    return listing.is_swap ? 'Request Swap' : 'Buy Now';
  }

  Widget _details_table(Listing listing) {
    return DetailsTable(
      rows: [
        MapEntry('Denomination', title_case(listing.denomination)),
        MapEntry('Year Released', '${listing.year}'),
        MapEntry('Series', listing.series),
        MapEntry('Condition', title_case(listing.condition)),
        if (listing.serial.isNotEmpty) MapEntry('Serial No.', listing.serial),
      ],
    );
  }
}
