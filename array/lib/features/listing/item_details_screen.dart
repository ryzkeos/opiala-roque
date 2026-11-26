import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import '../chat/chat_screen.dart';

class ItemDetailsScreen extends StatefulWidget {
  const ItemDetailsScreen({super.key, required this.listing});

  final Listing listing;

  @override
  State<ItemDetailsScreen> createState() => _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends State<ItemDetailsScreen> {
  bool _show_back = false;

  void _chat_seller() {
    final listing = widget.listing;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          person_name: listing.seller_name,
          person_role: 'Seller',
          item_label: '${listing.denomination} - ${listing.year} NDS',
          item_price: listing.price,
          seller_view: false,
          messages: MockData.buyer_conversation,
        ),
      ),
    );
  }

  Future<void> _buy_now() async {
    final listing = widget.listing;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog_context) => AlertDialog(
        title: const Text('Avail this item?'),
        content: Text(
          '${listing.denomination} - ${listing.year} for ${format_php(listing.price)}. '
          'The seller will be notified and you can arrange payment in chat.',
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Availed. ${listing.seller_name} has been notified.')),
    );
    _chat_seller();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final listing = widget.listing;
    final saved = state.is_saved(listing.id);
    final color = AppColors.for_denomination(listing.denomination);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Item details'),
        actions: [
          IconButton(
            onPressed: () => state.toggle_saved(listing.id),
            icon: Icon(
              saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: saved ? AppColors.accent : null,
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
            label: _show_back ? 'Back' : 'Front',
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
            '${listing.denomination} - ${listing.year} ${listing.series}',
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
          if (listing.is_rare) ...[
            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.centerLeft,
              child: StatusChip(label: 'Rare / Unique', tone: ChipTone.accent),
            ),
          ],
          const SizedBox(height: 16),
          _details_table(listing),
          if (listing.notes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Seller notes: ${listing.notes}',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 14),
          AppCard(
            child: Row(
              children: [
                UserAvatar(name: listing.seller_name, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.seller_name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Verified seller - ${listing.seller_sales} sales',
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _chat_seller,
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: const Text('Chat seller'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _buy_now,
                  icon: const Icon(Icons.shopping_cart_outlined),
                  label: const Text('Buy now'),
                ),
              ),
            ],
          ),
        ],
      ),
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
