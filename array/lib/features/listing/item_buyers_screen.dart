import 'package:flutter/material.dart';

import '../../core/widgets/marquee_text.dart';
import '../../core/data/models.dart';
import '../../core/widgets/label_text.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import '../chat/chat_screen.dart';

class _BuyersData {
  const _BuyersData(this.listing, this.buyers);

  final Listing? listing;
  final List<BuyerEntry> buyers;
}

class ItemBuyersScreen extends StatelessWidget {
  const ItemBuyersScreen({super.key, required this.listing_id});

  final int listing_id;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Item Buyers')),
      body: DataLoader<_BuyersData>(
        load: () async {
          final state = AppScope.read(context);
          final listing = await state.listings.get(listing_id);
          final buyers = await state.chats.buyers_for_listing(listing_id);
          return _BuyersData(listing, buyers);
        },
        builder: (context, data) {
          final listing = data.listing;
          if (listing == null) {
            return const Center(
              child: EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'Listing Not Found',
                message: 'It may have been deleted.',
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
              AppCard(
                color: scheme.primaryContainer,
                border_color: scheme.primary.withAlpha(90),
                child: Row(
                  children: [
                    PhotoBox(
                      color: AppColors.for_denomination(listing.denomination),
                      width: 64,
                      height: 64,
                      radius: 12,
                      photo: listing.front_photo,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MarqueeText(
                            listing.headline,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          LabelText(
                            (listing.is_swap ? 'Open to swap' : 'Listed at ${listing.price_text}'),
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 2),
                          LabelText(
                            '${data.buyers.length} Interested ${data.buyers.length == 1 ? 'Buyer' : 'Buyers'}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              MarqueeText(
                'Buyers Who Availed / Inquired',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              if (data.buyers.isEmpty)
                const EmptyState(
                  icon: Icons.groups_2_outlined,
                  title: 'No Buyers Yet',
                  message: 'When someone chats or avails this item, they show up here.',
                )
              else
                for (final buyer in data.buyers) ...[
                  _buyer_row(context, buyer),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }

  Widget _buyer_row(BuildContext context, BuyerEntry buyer) {
    final scheme = Theme.of(context).colorScheme;
    final availed = buyer.order_status != null;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          UserAvatar(name: buyer.name, size: 46, photo: buyer.avatar),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  short_name(buyer.name),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                LabelText(
                  '${availed ? 'Availed' : 'Inquired'} - ${date_label(buyer.created_at)}',
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                StatusChip(
                  label: _status_label(buyer.order_status),
                  tone: _status_tone(buyer.order_status),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 42),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ChatScreen(thread_id: buyer.thread_id),
              ),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
            label: const LabelText('Chat'),
          ),
        ],
      ),
    );
  }

  String _status_label(OrderStatus? status) {
    switch (status) {
      case null:
        return 'Chatting';
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.paid:
        return 'Paid';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  ChipTone _status_tone(OrderStatus? status) {
    switch (status) {
      case null:
        return ChipTone.info;
      case OrderStatus.pending:
        return ChipTone.warning;
      case OrderStatus.paid:
        return ChipTone.success;
      case OrderStatus.completed:
        return ChipTone.success;
      case OrderStatus.cancelled:
        return ChipTone.neutral;
    }
  }
}
