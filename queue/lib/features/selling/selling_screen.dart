import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/format/line_labels.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/fit_button.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';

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
        builder: (context, lines, refresh) {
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
  final TextEditingController _message = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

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
                message: _message.text.trim(),
              )
            : state.client.reject_buyer(
                token,
                widget.line.item.id,
                entry.person_id,
                message: _message.text.trim(),
              ),
      );
      _message.clear();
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = widget.line.item;
    final front = _front;
    final live = _live;
    final availed = _availed;
    final reserved_name = widget.line.reserved_name;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: MarqueeText(
                  '${title_case(item.denomination)} ${item.year}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: line_count_label(widget.line.live_count),
                tone: widget.line.live_count == 0
                    ? ChipTone.neutral
                    : ChipTone.warning,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: LabelText(
              format_price(item.price),
              style:
                  TextStyle(fontWeight: FontWeight.w900, color: scheme.primary),
            ),
          ),
          if (reserved_name != null) ...[
            const SizedBox(height: 10),
            LabelText(
              'Reserved For ${short_name(reserved_name)}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ],
          if (front != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.primary.withAlpha(18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: scheme.primary.withAlpha(70)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _PersonAvatar(
                          key: ValueKey(front.person_id),
                          person_id: front.person_id,
                          version: front.person_avatar,
                          name: front.person_name,
                          has_avatar: front.has_avatar),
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
                              front.position == null
                                  ? 'First In Line'
                                  : 'First In Line - Position ${front.position}',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusChip(
                        label: 'Now Serving',
                        tone: ChipTone.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (front.entry.status == EntryStatus.turn) ...[
                    TextField(
                      controller: _message,
                      maxLength: 200,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Add A Message',
                        labelText: 'Message',
                        counterText: '',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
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
                  ] else
                    LabelText(
                      'Waiting for the first buyer to confirm.',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
          for (final entry in live.skip(front == null ? 0 : 1)) ...[
            const SizedBox(height: 10),
            _entry_row(context, entry),
          ],
          for (final entry in availed) ...[
            const SizedBox(height: 10),
            _entry_row(context, entry),
          ],
        ],
      ),
    );
  }

  Widget _entry_row(BuildContext context, OwnerEntry entry) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        SizedBox(
          width: 28,
          child: LabelText(
            entry.position == null ? '-' : '${entry.position}',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        UserAvatar(name: entry.person_name, size: 32),
        const SizedBox(width: 8),
        Expanded(child: LabelText(short_name(entry.person_name))),
        const SizedBox(width: 8),
        StatusChip(
          label: status_label(entry.entry.status),
          tone: entry.entry.status == EntryStatus.turn
              ? ChipTone.success
              : entry.entry.status == EntryStatus.availed
                  ? ChipTone.info
                  : ChipTone.neutral,
        ),
      ],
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
