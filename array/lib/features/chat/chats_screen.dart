import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/data/models.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import '../listing/item_details_screen.dart';
import 'chat_screen.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  static const List<String> _filters = ['All', 'Inquiries', 'Paid'];
  int _filter_index = 0;
  String _query = '';

  int _price_for(String label) {
    if (label.contains('PHP 500')) return 4500;
    if (label.contains('PHP 100')) return 950;
    if (label.contains('PHP 20')) return 300;
    return 0;
  }

  Listing _listing_for(String label) {
    if (label.contains('PHP 100')) return MockData.latest_listings()[0];
    if (label.contains('PHP 20')) return MockData.latest_listings()[1];
    return MockData.featured_one();
  }

  List<ChatThread> _visible(bool seller) {
    final source = seller ? MockData.seller_chats : MockData.buyer_chats;
    return source.where((thread) {
      if (seller) {
        final filter = _filters[_filter_index];
        if (filter == 'Inquiries' && thread.tag != ChatTag.inquiry) return false;
        if (filter == 'Paid' && thread.tag != ChatTag.paid) return false;
        return true;
      }
      final needle = _query.trim().toLowerCase();
      if (needle.isEmpty) return true;
      return thread.person_name.toLowerCase().contains(needle) ||
          thread.item_label.toLowerCase().contains(needle) ||
          thread.last_message.toLowerCase().contains(needle);
    }).toList();
  }

  void _open(ChatThread thread, bool seller) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          person_name: thread.person_name,
          person_role: seller ? 'Buyer' : 'Seller',
          item_label: thread.item_label,
          item_price: _price_for(thread.item_label),
          seller_view: seller,
          messages: seller
              ? MockData.seller_conversation
              : MockData.buyer_conversation,
          on_view_item: seller
              ? null
              : () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ItemDetailsScreen(listing: _listing_for(thread.item_label)),
                    ),
                  ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final seller = state.is_seller;
    final threads = _visible(seller);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          IconButton(
            onPressed: () {},
            icon: Icon(seller ? Icons.groups_2_outlined : Icons.add_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          24,
        ),
        children: [
          if (seller)
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final selected = i == _filter_index;
                  return ChoiceChip(
                    label: Text(_filters[i]),
                    selected: selected,
                    onSelected: (_) => setState(() => _filter_index = i),
                    showCheckmark: false,
                    selectedColor: scheme.primary,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? scheme.onPrimary : scheme.onSurface,
                    ),
                    side: BorderSide(
                      color: selected ? scheme.primary : scheme.outline,
                    ),
                    shape: const StadiumBorder(),
                  );
                },
              ),
            )
          else
            TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search conversations',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: scheme.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: scheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: scheme.primary, width: 2),
                ),
              ),
            ),
          const SizedBox(height: 14),
          if (threads.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  'No conversations found.',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            )
          else
            for (final thread in threads) ...[
              _thread_row(thread, seller),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Widget _thread_row(ChatThread thread, bool seller) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(12),
      on_tap: () => _open(thread, seller),
      child: Row(
        children: [
          UserAvatar(name: thread.person_name, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  thread.person_name,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 1),
                Text(
                  thread.item_label,
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 3),
                Text(
                  thread.last_message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: thread.unread ? FontWeight.w800 : FontWeight.w400,
                    color: thread.unread ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                thread.time_label,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              if (seller)
                StatusChip(label: _tag_label(thread.tag), tone: _tag_tone(thread.tag))
              else if (thread.unread)
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.primary,
                  ),
                )
              else
                const SizedBox(height: 12),
            ],
          ),
        ],
      ),
    );
  }

  String _tag_label(ChatTag tag) {
    switch (tag) {
      case ChatTag.inquiry:
        return 'Inquiry';
      case ChatTag.paid:
        return 'Paid';
      case ChatTag.sold:
        return 'Sold';
    }
  }

  ChipTone _tag_tone(ChatTag tag) {
    switch (tag) {
      case ChatTag.inquiry:
        return ChipTone.info;
      case ChatTag.paid:
        return ChipTone.success;
      case ChatTag.sold:
        return ChipTone.neutral;
    }
  }
}
