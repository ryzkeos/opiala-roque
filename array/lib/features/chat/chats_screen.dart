import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_pills.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import 'chat_screen.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  static const List<String> _filters = ['All', 'Selling', 'Buying'];
  int _filter_index = 0;
  String _query = '';

  List<ChatThread> _visible(List<ChatThread> threads) {
    final filter = _filters[_filter_index];
    final needle = _query.trim().toLowerCase();
    return threads.where((thread) {
      if (filter == 'Selling' && !thread.as_seller) return false;
      if (filter == 'Buying' && thread.as_seller) return false;
      if (needle.isEmpty) return true;
      return thread.other_name.toLowerCase().contains(needle) ||
          thread.label.toLowerCase().contains(needle) ||
          thread.last_message.toLowerCase().contains(needle);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Chats')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.page_padding,
          4,
          AppTheme.page_padding,
          24,
        ),
        children: [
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
          const SizedBox(height: 12),
          FilterPills(
            labels: _filters,
            selected: _filter_index,
            on_selected: (value) => setState(() => _filter_index = value),
          ),
          const SizedBox(height: 14),
          DataLoader<List<ChatThread>>(
            load: () => state.chats.threads_for(state.user_id),
            builder: (context, threads) {
              final visible = _visible(threads);
              if (visible.isEmpty) {
                return EmptyState(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: threads.isEmpty
                      ? 'No Conversations Yet'
                      : 'No Conversations Found',
                  message: threads.isEmpty
                      ? 'Chat a collector from an item, or wait for someone to avail yours.'
                      : 'Try another filter or search.',
                );
              }
              return Column(
                children: [
                  for (final thread in visible) ...[
                    _thread_row(thread),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _thread_row(ChatThread thread) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(12),
      on_tap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ChatScreen(thread_id: thread.id)),
      ),
      child: Row(
        children: [
          UserAvatar(name: thread.other_name, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  short_name(thread.other_name),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 1),
                MarqueeText(
                  '${thread.as_seller ? 'Selling' : 'Buying'}: ${title_case(thread.label)}',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 3),
                Text(
                  thread.last_message.isEmpty
                      ? 'No messages yet'
                      : thread.last_message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: thread.unread ? FontWeight.w800 : FontWeight.w400,
                    color: thread.unread
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (thread.unread) ...[
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  LabelText(
                    time_label(thread.last_at),
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              StatusChip(label: _tag_label(thread.tag), tone: _tag_tone(thread.tag)),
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
      case ChatTag.availed:
        return 'Availed';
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
      case ChatTag.availed:
        return ChipTone.warning;
      case ChatTag.paid:
        return ChipTone.success;
      case ChatTag.sold:
        return ChipTone.neutral;
    }
  }
}
