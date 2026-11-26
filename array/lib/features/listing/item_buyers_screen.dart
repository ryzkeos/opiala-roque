import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import '../chat/chat_screen.dart';

class ItemBuyersScreen extends StatelessWidget {
  const ItemBuyersScreen({super.key, required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.for_denomination(listing.denomination);
    final buyers = MockData.item_buyers;
    return Scaffold(
      appBar: AppBar(title: const Text('Item buyers')),
      body: ListView(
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
                PhotoBox(color: color, width: 64, height: 64, radius: 12),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${listing.denomination} - ${listing.title}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Listed at ${format_php(listing.price)}',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${buyers.length} interested buyers',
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
          Text(
            'Buyers who availed / inquired',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          for (final buyer in buyers) ...[
            _buyer_row(context, buyer),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _buyer_row(BuildContext context, BuyerEntry buyer) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Row(
        children: [
          UserAvatar(name: buyer.name, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  buyer.name,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 2),
                Text(
                  buyer.date_label,
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                StatusChip(
                  label: _status_label(buyer.status),
                  tone: _status_tone(buyer.status),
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
                builder: (_) => ChatScreen(
                  person_name: buyer.name,
                  person_role: 'Buyer',
                  item_label: '${listing.denomination} - ${listing.year} NDS',
                  item_price: listing.price,
                  seller_view: true,
                  messages: MockData.seller_conversation,
                ),
              ),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
            label: const Text('Chat'),
          ),
        ],
      ),
    );
  }

  String _status_label(BuyerStatus status) {
    switch (status) {
      case BuyerStatus.paid:
        return 'Paid';
      case BuyerStatus.pending:
        return 'Pending';
      case BuyerStatus.chatting:
        return 'Chatting';
    }
  }

  ChipTone _status_tone(BuyerStatus status) {
    switch (status) {
      case BuyerStatus.paid:
        return ChipTone.success;
      case BuyerStatus.pending:
        return ChipTone.warning;
      case BuyerStatus.chatting:
        return ChipTone.info;
    }
  }
}
