import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/format/line_labels.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/chip_row.dart';
import '../../core/widgets/fit_button.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/item_photo.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';

int _line_rank(OwnerLine line) {
  if (line.reserved_name != null) return 2;
  final live = line.entries.where(
    (e) =>
        e.entry.status == EntryStatus.waiting ||
        e.entry.status == EntryStatus.turn,
  );
  if (live.isEmpty) return 3;
  return live.any((e) => e.entry.status == EntryStatus.turn) ? 0 : 1;
}

List<OwnerLine> _by_priority(List<OwnerLine> lines) {
  final ordered = List<OwnerLine>.of(lines);
  ordered.sort((a, b) {
    final rank = _line_rank(a).compareTo(_line_rank(b));
    return rank != 0 ? rank : lines.indexOf(a).compareTo(lines.indexOf(b));
  });
  return ordered;
}

class SellingScreen extends StatelessWidget {
  const SellingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Selling')),
      body: AsyncView<List<OwnerLine>>(
        reload_key: state.refresh_tick,
        load: (_) => state.run((token) => state.client.owner_lines(token)),
        builder: (context, raw_lines, refresh) {
          final lines = _by_priority(raw_lines);
          return RefreshIndicator(
            onRefresh: refresh,
            child: lines.isEmpty
                ? ListView(
                    children: const [
                      EmptyState(
                        icon: Icons.sell_outlined,
                        title: 'Nothing for Sale',
                        message:
                            'List an item in Peso Collector. Buyers lined up for it show here.',
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.page_padding,
                      4,
                      AppTheme.page_padding,
                      24,
                    ),
                    itemCount: lines.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _OwnerCard(
                      key: ValueKey(lines[index].item.id),
                      line: lines[index],
                      on_served: refresh,
                    ),
                  ),
          );
        },
      ),
    );
  }
}

class _OwnerCard extends StatefulWidget {
  const _OwnerCard({
    super.key,
    required this.line,
    required this.on_served,
  });

  final OwnerLine line;
  final Future<void> Function() on_served;

  @override
  State<_OwnerCard> createState() => _OwnerCardState();
}

class _OwnerCardState extends State<_OwnerCard> {
  bool _busy = false;

  List<OwnerEntry> get _live => widget.line.entries
      .where(
        (e) =>
            e.entry.status == EntryStatus.waiting ||
            e.entry.status == EntryStatus.turn,
      )
      .toList();

  List<OwnerEntry> get _availed => widget.line.entries
      .where((e) => e.entry.status == EntryStatus.availed)
      .toList();

  OwnerEntry? get _front {
    if (widget.line.reserved_name != null) return null;
    final live = _live;
    if (live.isEmpty) return null;
    final turn = live.where((e) => e.entry.status == EntryStatus.turn);
    return turn.isEmpty ? live.first : turn.first;
  }

  Future<void> _serve(OwnerEntry entry, bool approve) async {
    if (_busy) return;
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await state.run(
        (token) => approve
            ? state.client.approve_buyer(
                token,
                widget.line.item.id,
                entry.person_id,
                message: '',
              )
            : state.client.reject_buyer(
                token,
                widget.line.item.id,
                entry.person_id,
                message: '',
              ),
      );
      state.refresh();
      await widget.on_served();
    } on Exception catch (error) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _send(OwnerEntry entry, String text) async {
    final body = text.trim();
    if (body.isEmpty || _busy) return false;
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await state.run(
        (token) => state.client.send_message(
          token,
          widget.line.item.id,
          entry.person_id,
          body,
        ),
      );
      messenger.showSnackBar(const SnackBar(content: Text('Message sent.')));
      return true;
    } on Exception catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _message_buyer(OwnerEntry entry) async {
    final text = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => _MessageSheet(name: short_name(entry.person_name)),
    );
    if (text == null || !mounted) return;
    await _send(entry, text);
  }

  Widget _person(OwnerEntry entry, {double size = 44}) => _PersonAvatar(
    key: ValueKey('${entry.person_id}_${entry.person_avatar}'),
    person_id: entry.person_id,
    version: entry.person_avatar,
    name: entry.person_name,
    has_avatar: entry.has_avatar,
  );

  Widget _note(BuildContext context, OwnerEntry entry) {
    final scheme = Theme.of(context).colorScheme;
    final item = widget.line.item;
    final has_offer = entry.offer > 0 && !item.is_swap;
    final has_message = entry.message.isNotEmpty;
    if (!has_offer && !has_message) {
      return LabelText(
        'No message or offer.',
        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
      );
    }
    final gap = item.price - entry.offer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (has_offer)
          Row(
            children: [
              StatusChip(
                label: 'Offer ${format_php(entry.offer)}',
                tone: ChipTone.info,
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: gap <= 0
                    ? 'Meets Asking'
                    : '${format_php(gap)} Below Asking',
                tone: gap <= 0 ? ChipTone.success : ChipTone.warning,
              ),
            ],
          ),
        if (has_offer && has_message) const SizedBox(height: 8),
        if (has_message)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.outline),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.format_quote_rounded,
                  size: 18,
                  color: scheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    entry.message,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(height: 1.35),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _front_panel(BuildContext context, OwnerEntry front) {
    final scheme = Theme.of(context).colorScheme;
    final on_turn = front.entry.status == EntryStatus.turn;
    final until = front.entry.turn_until;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.primary.withAlpha(18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.primary.withAlpha(70)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: StatusChip(label: 'Now Serving', tone: ChipTone.success),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _person(front),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      short_name(front.person_name),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    LabelText(
                      on_turn
                          ? (until != null ? time_left(until) : 'Ready To Decide')
                          : 'Waiting To Confirm',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Send Message',
                onPressed: _busy ? null : () => _message_buyer(front),
                icon: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _note(context, front),
          if (on_turn) ...[
            const SizedBox(height: 12),
            FitRow(
              children: [
                FitButton(
                  label: 'Approve',
                  icon: Icons.check_rounded,
                  busy: _busy,
                  on_pressed: _busy ? null : () => _serve(front, true),
                ),
                FitButton(
                  label: 'Reject',
                  icon: Icons.close_rounded,
                  outlined: true,
                  destructive: true,
                  busy: _busy,
                  on_pressed: _busy ? null : () => _serve(front, false),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _entry_row(
    BuildContext context,
    OwnerEntry entry, {
    bool reserved = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final item = widget.line.item;
    final detail = <String>[
      if (entry.offer > 0 && !item.is_swap) format_php(entry.offer),
      if (entry.message.isNotEmpty) entry.message,
    ];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outline),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: reserved
                ? Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: scheme.primary,
                  )
                : LabelText(
                    entry.position == null ? '-' : '${entry.position}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
          ),
          UserAvatar(name: entry.person_name, size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  short_name(entry.person_name),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (detail.isNotEmpty)
                  LabelText(
                    detail.join('  |  '),
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          if (reserved) ...[
            const SizedBox(width: 6),
            const StatusChip(label: 'Reserved', tone: ChipTone.success),
          ],
          IconButton(
            tooltip: 'Send Message',
            onPressed: _busy ? null : () => _message_buyer(entry),
            icon: Icon(Icons.chat_bubble_outline_rounded, color: scheme.primary),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = widget.line.item;
    final front = _front;
    final waiting = _live.skip(front == null ? 0 : 1).toList();
    final availed = _availed;
    final reserved_name = widget.line.reserved_name;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 64,
                child: ItemPhoto(
                  item: item,
                  side: PhotoSide.front,
                  height: 64,
                  width: 64,
                  radius: 12,
                  show_label: false,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      '${title_case(item.denomination)} ${item.year}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    LabelText(
                      item.is_swap ? 'For Swap' : format_price(item.price),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ChipRow(
                      children: [
                        StatusChip(
                          label: line_count_label(widget.line.live_count),
                          tone: widget.line.live_count == 0
                              ? ChipTone.neutral
                              : ChipTone.warning,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (front != null) ...[
            const SizedBox(height: 12),
            _front_panel(context, front),
          ],
          if (availed.isNotEmpty) ...[
            const SizedBox(height: 12),
            LabelText('Reserved', style: Theme.of(context).textTheme.titleSmall),
            for (final entry in availed) ...[
              const SizedBox(height: 8),
              _entry_row(context, entry, reserved: true),
            ],
          ] else if (reserved_name != null) ...[
            const SizedBox(height: 12),
            LabelText(
              'Reserved For ${short_name(reserved_name)}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ],
          if (waiting.isNotEmpty) ...[
            const SizedBox(height: 12),
            LabelText('Up Next', style: Theme.of(context).textTheme.titleSmall),
            for (final entry in waiting) ...[
              const SizedBox(height: 8),
              _entry_row(context, entry),
            ],
          ],
        ],
      ),
    );
  }
}

class _MessageSheet extends StatefulWidget {
  const _MessageSheet({required this.name});

  final String name;

  @override
  State<_MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState extends State<_MessageSheet> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppTheme.page_padding,
        0,
        AppTheme.page_padding,
        24 + inset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabelText(
            'Message ${widget.name}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            autofocus: true,
            maxLength: 200,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Message',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          FitRow(
            children: [
              FitButton(
                label: 'Cancel',
                icon: Icons.close_rounded,
                outlined: true,
                on_pressed: () => Navigator.of(context).pop(),
              ),
              FitButton(
                label: 'Send',
                icon: Icons.send_rounded,
                on_pressed: () {
                  final value = _text.text.trim();
                  if (value.isEmpty) return;
                  Navigator.of(context).pop(value);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PersonAvatar extends StatefulWidget {
  const _PersonAvatar({
    super.key,
    required this.person_id,
    required this.version,
    required this.name,
    required this.has_avatar,
  });

  final int person_id;
  final String? version;
  final String name;
  final bool has_avatar;

  @override
  State<_PersonAvatar> createState() => _PersonAvatarState();
}

class _PersonAvatarState extends State<_PersonAvatar> {
  Future<String?>? _photo;

  @override
  void initState() {
    super.initState();
    _photo = _load();
  }

  @override
  void didUpdateWidget(covariant _PersonAvatar old_widget) {
    super.didUpdateWidget(old_widget);
    if (old_widget.person_id != widget.person_id ||
        old_widget.version != widget.version ||
        old_widget.has_avatar != widget.has_avatar) {
      _photo = _load();
    }
  }

  Future<String?> _load() async {
    if (!widget.has_avatar) return null;
    final state = AppScope.read(context);
    try {
      return await state.client
          .avatar_path(state.token, widget.person_id, widget.version);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _photo,
      builder: (context, snapshot) => UserAvatar(
        name: widget.name,
        size: 44,
        photo: snapshot.data,
      ),
    );
  }
}
