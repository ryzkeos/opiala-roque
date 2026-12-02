import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/errors/app_exception.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/storage/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/justify_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/photo_source_sheet.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';
import '../listing/item_details_screen.dart';
import '../listing/my_listing_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.thread_id});

  final int thread_id;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  ThreadInfo? _info;
  List<ChatMessage> _messages = const [];
  bool _loaded = false;
  bool _started = false;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final state = AppScope.read(context);
    final info = await state.chats.thread_info(widget.thread_id);
    final messages = await state.chats.messages(widget.thread_id);
    if (!mounted) return;
    setState(() {
      _info = info;
      _messages = messages;
      _loaded = true;
    });
    _scroll_to_end();
    await state.chats.mark_read(widget.thread_id, state.user_id);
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

  Future<void> _send({String? photo}) async {
    final state = AppScope.read(context);
    final text = _input.text;
    if (text.trim().isEmpty && photo == null) return;
    _input.clear();
    await state.chats.send(
      widget.thread_id,
      state.user_id,
      body: photo == null ? text : '',
      photo: photo,
    );
    await _load();
  }

  Future<void> _attach() async {
    final name = await pick_photo(context);
    if (name == null || !mounted) return;
    await _send(photo: name);
  }

  Future<void> _run(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
      await _load();
    } on AppException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _mark_sold() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog_context) => AlertDialog(
        title: Text(_info?.offer == ListingOffer.swap ? 'Mark as Swapped?' : 'Mark as Sold?'),
        content: const Text(
          'The item moves into the buyer\'s collection and other open offers are cancelled.',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog_context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.of(dialog_context).pop(true),
            child: Text(_info?.offer == ListingOffer.swap ? 'Mark Swapped' : 'Mark Sold'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final state = AppScope.read(context);
    await _run(() => state.chats.mark_sold(widget.thread_id));
  }

  Future<void> _cancel_order() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog_context) => AlertDialog(
        title: const Text('Cancel This Order?'),
        content: const Text(
          'The item becomes available to other buyers again.',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog_context).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.of(dialog_context).pop(true),
            child: const Text('Cancel Order'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final state = AppScope.read(context);
    await _run(() => state.chats.cancel_order(widget.thread_id, state.user_id));
  }

  void _open_photo(String name) {
    final file = PhotoStore.file_for(name);
    if (file == null) return;
    showDialog<void>(
      context: context,
      builder: (dialog_context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(child: Image.file(file, fit: BoxFit.contain)),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: () => Navigator.of(dialog_context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final info = _info;
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (info == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: Text(
            'This conversation is no longer available.',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final me_seller = info.seller_id == state.user_id;
    final other_name = me_seller ? info.buyer_name : info.seller_name;
    final order = info.order_status;
    final open_order =
        order == OrderStatus.pending || order == OrderStatus.paid;
    final can_cancel =
        open_order &&
        info.listing_status != ListingStatus.sold &&
        (me_seller || order == OrderStatus.pending);
    final show_actions =
        me_seller && order != null && order != OrderStatus.cancelled;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            UserAvatar(
              name: other_name,
              size: 40,
              photo: me_seller ? info.buyer_avatar : info.seller_avatar,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MarqueeText(
                    short_name(other_name),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  LabelText(
                    me_seller ? 'Buyer' : 'Seller',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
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
                _item_card(info, me_seller),
                const SizedBox(height: 14),
                if (_messages.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'Say hi to start the conversation.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                for (final message in _messages)
                  _bubble(message, message.sender_id == state.user_id),
                if (show_actions) ...[
                  const SizedBox(height: 8),
                  JustifyRow(
                    gap: 12,
                    children: [
                      if (info.offer == ListingOffer.sale)
                        OutlinedButton.icon(
                          onPressed: (_busy || order != OrderStatus.pending)
                              ? null
                              : () => _run(
                                  () => state.chats.mark_paid(widget.thread_id),
                                ),
                          icon: const Icon(Icons.check_circle_outline_rounded),
                          label: LabelText(
                            order == OrderStatus.pending
                                ? 'Mark as Paid'
                                : 'Paid',
                          ),
                        ),
                      OutlinedButton.icon(
                        onPressed:
                            (_busy || info.listing_status == ListingStatus.sold)
                            ? null
                            : _mark_sold,
                        icon: const Icon(Icons.verified_outlined),
                        label: LabelText(
                          info.listing_status == ListingStatus.sold
                              ? (info.offer == ListingOffer.swap ? 'Swapped' : 'Sold')
                              : (info.offer == ListingOffer.swap
                                    ? 'Mark as Swapped'
                                    : 'Mark as Sold'),
                        ),
                      ),
                    ],
                  ),
                ],
                if (can_cancel)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _busy ? null : _cancel_order,
                      style: TextButton.styleFrom(foregroundColor: scheme.error),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const LabelText('Cancel Order'),
                    ),
                  ),
              ],
            ),
          ),
          _composer(),
        ],
      ),
    );
  }

  Widget _item_card(ThreadInfo info, bool me_seller) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      color: scheme.surfaceContainerHighest,
      padding: const EdgeInsets.all(10),
      on_tap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => me_seller
              ? MyListingScreen(listing_id: info.listing_id)
              : ItemDetailsScreen(listing_id: info.listing_id),
        ),
      ),
      child: Row(
        children: [
          PhotoBox(
            color: AppColors.for_denomination(info.denomination),
            width: 48,
            height: 48,
            radius: 10,
            glyph_size: 20,
            photo: info.photo,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  title_case(info.label),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                MarqueeText(
                  me_seller && info.order_status != null
                      ? '${format_price(info.price)} - Availed by ${short_name(info.buyer_name).split(' ').first}'
                      : format_price(info.price),
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (info.listing_status == ListingStatus.sold)
            const StatusChip(label: 'Sold', tone: ChipTone.info),
        ],
      ),
    );
  }

  Widget _bubble(ChatMessage message, bool mine) {
    final scheme = Theme.of(context).colorScheme;
    final align = mine ? Alignment.centerRight : Alignment.centerLeft;
    if (message.photo != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Align(
          alignment: align,
          child: GestureDetector(
            onTap: () => _open_photo(message.photo!),
            child: PhotoBox(
              color: AppColors.primary,
              width: 200,
              height: 150,
              radius: 16,
              photo: message.photo,
            ),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.body,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.3,
                    color: mine ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  time_label(message.created_at),
                  style: TextStyle(
                    fontSize: 10,
                    color: (mine ? scheme.onPrimary : scheme.onSurface)
                        .withAlpha(170),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _composer() {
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
                  textCapitalization: TextCapitalization.sentences,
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
                onPressed: () => _send(),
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
