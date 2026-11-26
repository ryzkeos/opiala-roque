import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.person_name,
    required this.person_role,
    required this.item_label,
    required this.item_price,
    required this.seller_view,
    required this.messages,
    this.on_view_item,
  });

  final String person_name;
  final String person_role;
  final String item_label;
  final int item_price;
  final bool seller_view;
  final List<ChatMessage> messages;
  final VoidCallback? on_view_item;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  late List<ChatMessage> _messages;
  bool _paid = false;
  bool _sold = false;

  @override
  void initState() {
    super.initState();
    _messages = List.of(widget.messages);
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scroll_to_end() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _send() {
    final value = _input.text.trim();
    if (value.isEmpty) return;
    setState(() {
      _messages.add(ChatMessage(text: value, from_me: true));
      _input.clear();
    });
    _scroll_to_end();
  }

  void _attach() {
    setState(() {
      _messages.add(const ChatMessage(text: '', from_me: true, is_photo: true));
    });
    _scroll_to_end();
  }

  void _mark_paid() {
    setState(() {
      _paid = true;
      _messages.add(
        const ChatMessage(text: 'Payment confirmed.', from_me: true),
      );
    });
    _scroll_to_end();
  }

  Future<void> _mark_sold() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog_context) => AlertDialog(
        title: const Text('Mark as sold?'),
        content: Text('Close ${widget.item_label} for ${widget.person_name}.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog_context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.of(dialog_context).pop(true),
            child: const Text('Mark sold'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _sold = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Marked as sold.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            UserAvatar(name: widget.person_name, size: 40),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.person_name,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${widget.person_role} - online',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(
                AppTheme.page_padding,
                4,
                AppTheme.page_padding,
                12,
              ),
              children: [
                _item_card(context),
                const SizedBox(height: 14),
                for (final message in _messages) _bubble(context, message),
                if (widget.seller_view) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _paid ? null : _mark_paid,
                          icon: const Icon(Icons.check_circle_outline_rounded),
                          label: Text(_paid ? 'Paid' : 'Mark as paid'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _sold ? null : _mark_sold,
                          icon: const Icon(Icons.verified_outlined),
                          label: Text(_sold ? 'Sold' : 'Mark as sold'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          _composer(context),
        ],
      ),
    );
  }

  Widget _item_card(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final denomination = widget.item_label.split(' - ').first;
    final color = AppColors.for_denomination(denomination);
    return AppCard(
      color: scheme.surfaceContainerHighest,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          PhotoBox(color: color, width: 48, height: 48, radius: 10, glyph_size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.item_label,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.seller_view
                      ? '${format_php(widget.item_price)} - Availed by ${widget.person_name.split(' ').first}'
                      : format_php(widget.item_price),
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (!widget.seller_view && widget.on_view_item != null)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, 36),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: widget.on_view_item,
              child: const Text('View'),
            ),
          if (_sold) const StatusChip(label: 'Sold', tone: ChipTone.info),
        ],
      ),
    );
  }

  Widget _bubble(BuildContext context, ChatMessage message) {
    final scheme = Theme.of(context).colorScheme;
    final mine = message.from_me;
    final align = mine ? Alignment.centerRight : Alignment.centerLeft;
    if (message.is_photo) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Align(
          alignment: align,
          child: PhotoBox(
            color: AppColors.primary,
            width: 200,
            height: 130,
            radius: 16,
            glyph_size: 44,
            label: 'Photo',
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: align,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: mine ? scheme.primary : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(mine ? 18 : 4),
                bottomRight: Radius.circular(mine ? 4 : 18),
              ),
            ),
            child: Text(
              message.text,
              style: TextStyle(
                fontSize: 15,
                height: 1.3,
                color: mine ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _composer(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      elevation: 6,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              IconButton.outlined(
                onPressed: _attach,
                icon: const Icon(Icons.attach_file_rounded),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _input,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Type a message...',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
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
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(88, 46),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                onPressed: _send,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('Send'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
