import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/fit_button.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/user_avatar.dart';

List<OwnerEntry> live_entries(OwnerLine line) => line.entries
    .where(
      (e) =>
          e.entry.status == EntryStatus.waiting ||
          e.entry.status == EntryStatus.turn,
    )
    .toList();

List<OwnerEntry> availed_entries(OwnerLine line) => line.entries
    .where((e) => e.entry.status == EntryStatus.availed)
    .toList();

OwnerEntry? front_entry(OwnerLine line) {
  if (line.reserved_name != null) return null;
  final live = live_entries(line);
  if (live.isEmpty) return null;
  final turn = live.where((e) => e.entry.status == EntryStatus.turn);
  return turn.isEmpty ? live.first : turn.first;
}

Future<bool> send_buyer_message(
  BuildContext context,
  OwnerLine line,
  OwnerEntry entry,
) async {
  final text = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => MessageSheet(name: short_name(entry.person_name)),
  );
  if (text == null || text.trim().isEmpty || !context.mounted) return false;
  final state = AppScope.read(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await state.run(
      (token) => state.client.send_message(
        token,
        line.item.id,
        entry.person_id,
        text.trim(),
      ),
    );
    messenger.showSnackBar(const SnackBar(content: Text('Message sent.')));
    return true;
  } on Exception catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    return false;
  }
}

Future<bool> serve_buyer(
  BuildContext context,
  OwnerLine line,
  OwnerEntry entry, {
  required bool approve,
}) async {
  final name = short_name(entry.person_name);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(approve ? 'Approve $name?' : 'Reject $name?'),
      content: Text(
        approve
            ? 'This reserves the item for $name and opens an order.'
            : '$name cannot join this line again for 24 hours.',
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialog).pop(true),
          child: Text(approve ? 'Approve' : 'Reject'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  final state = AppScope.read(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await state.run(
      (token) => approve
          ? state.client.approve_buyer(
              token,
              line.item.id,
              entry.person_id,
              message: '',
            )
          : state.client.reject_buyer(
              token,
              line.item.id,
              entry.person_id,
              message: '',
            ),
    );
    return true;
  } on Exception catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    return false;
  }
}

class BuyerNote extends StatelessWidget {
  const BuyerNote({super.key, required this.item, required this.entry});

  final Item item;
  final OwnerEntry entry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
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
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusChip(
                label: 'Offer ${format_php(entry.offer)}',
                tone: ChipTone.info,
              ),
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
                    maxLines: 5,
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
}

class MessageSheet extends StatefulWidget {
  const MessageSheet({super.key, required this.name});

  final String name;

  @override
  State<MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState extends State<MessageSheet> {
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

class PersonAvatar extends StatefulWidget {
  const PersonAvatar({super.key, required this.entry, this.size = 44});

  final OwnerEntry entry;
  final double size;

  @override
  State<PersonAvatar> createState() => _PersonAvatarState();
}

class _PersonAvatarState extends State<PersonAvatar> {
  Future<String?>? _photo;

  @override
  void initState() {
    super.initState();
    _photo = _load();
  }

  @override
  void didUpdateWidget(covariant PersonAvatar old_widget) {
    super.didUpdateWidget(old_widget);
    final before = old_widget.entry;
    final now = widget.entry;
    if (before.person_id != now.person_id ||
        before.person_avatar != now.person_avatar ||
        before.has_avatar != now.has_avatar) {
      _photo = _load();
    }
  }

  Future<String?> _load() async {
    final entry = widget.entry;
    if (!entry.has_avatar) return null;
    final state = AppScope.read(context);
    try {
      return await state.client
          .avatar_path(state.token, entry.person_id, entry.person_avatar);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _photo,
      builder: (context, snapshot) => UserAvatar(
        name: widget.entry.person_name,
        size: widget.size,
        photo: snapshot.data,
      ),
    );
  }
}
