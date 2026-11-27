import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/reserved_chip.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import 'listing_labels.dart';
import 'item_buyers_screen.dart';
import 'post_item_screen.dart';

class MyListingScreen extends StatefulWidget {
  const MyListingScreen({super.key, required this.listing_id});

  final int listing_id;

  @override
  State<MyListingScreen> createState() => _MyListingScreenState();
}

class _MyListingScreenState extends State<MyListingScreen> {
  bool _show_back = false;

  Future<void> _confirm({
    required String title,
    required String body,
    required String action,
    required Future<void> Function() on_confirm,
    bool destructive = false,
  }) async {
    final scheme = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog_context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog_context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(100, 44),
              backgroundColor: destructive ? scheme.error : null,
            ),
            onPressed: () => Navigator.of(dialog_context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (ok == true) await on_confirm();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DataLoader<Listing?>(
      load: () => AppScope.read(context).listings.get(widget.listing_id),
      builder: (context, listing) {
        if (listing == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('My listing')),
            body: const Center(
              child: EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'Listing not found',
                message: 'It may have been deleted.',
              ),
            ),
          );
        }
        final state = AppScope.read(context);
        final color = AppColors.for_denomination(listing.denomination);
        final sold = listing.status == ListingStatus.sold;
        final draft = listing.status == ListingStatus.draft;
        final reserved = listing.is_reserved && !sold;
        final photo = _show_back ? listing.back_photo : listing.front_photo;
        final rows = <MapEntry<String, String>>[
          MapEntry('Denomination', listing.denomination),
          MapEntry('Year released', '${listing.year}'),
          MapEntry('Series', listing.series),
          MapEntry('Condition', listing.condition),
          if (listing.serial.isNotEmpty) MapEntry('Serial no.', listing.serial),
          MapEntry('Array slot', '[${listing.slot_index}]'),
        ];
        return Scaffold(
          appBar: AppBar(
            title: const Text('My listing'),
            actions: [
              IconButton(
                tooltip: 'Edit',
                onPressed: (sold || reserved)
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PostItemScreen(listing: listing),
                        ),
                      ),
                icon: const Icon(Icons.edit_outlined),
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
                label: photo == null ? (_show_back ? 'No back photo' : 'No photo') : null,
                photo: photo,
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
                listing.headline,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      format_php(listing.price),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  if (listing.is_rare) ...[
                    const StatusChip(label: 'Rare', tone: ChipTone.accent),
                    const SizedBox(width: 8),
                  ],
                  StatusChip(
                    label: listing_status_label(listing.status),
                    tone: listing_status_tone(listing.status),
                  ),
                  if (reserved) ...[
                    const SizedBox(width: 8),
                    ReservedChip(listing: listing),
                  ],
                ],
              ),
              if (reserved) ...[
                const SizedBox(height: 10),
                Text(
                  'A buyer reserved this item. Mark it paid or sold from the chat, or cancel the order there to edit or delete it.',
                  style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: StatTile(value: '${listing.views}', label: 'Views'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      value: '${listing.saved_count}',
                      label: 'Saved',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatTile(
                      value: '${listing.buyer_count}',
                      label: 'Buyers',
                      highlight: true,
                      on_tap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ItemBuyersScreen(listing_id: listing.id),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.radius_card),
                  border: Border.all(color: scheme.outline),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < rows.length; i++)
                      Container(
                        color: i.isOdd
                            ? scheme.surfaceContainerHighest
                            : scheme.surface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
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
              ),
              if (listing.notes.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Notes: ${listing.notes}',
                  style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
                ),
              ],
              const SizedBox(height: 16),
              if (draft)
                FilledButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await state.listings.publish(listing.id);
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Item posted.')),
                    );
                  },
                  icon: const Icon(Icons.upload_rounded),
                  label: const Text('Post item'),
                )
              else
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ItemBuyersScreen(listing_id: listing.id),
                    ),
                  ),
                  icon: const Icon(Icons.groups_2_outlined),
                  label: Text('View buyers (${listing.buyer_count})'),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (sold || reserved)
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PostItemScreen(listing: listing),
                              ),
                            ),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit listing'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (sold || draft)
                          ? null
                          : () => _confirm(
                              title: 'Mark as sold?',
                              body:
                                  'This listing will close and open offers are cancelled.',
                              action: 'Mark sold',
                              on_confirm: () => state.listings.mark_sold(listing.id),
                            ),
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text('Mark as sold'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  onPressed: reserved
                      ? () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Cancel the open order in chat before deleting.',
                            ),
                          ),
                        )
                      : () => _confirm(
                    title: 'Delete listing?',
                    body: 'Its chats and photos are removed too. This cannot be undone.',
                    action: 'Delete',
                    destructive: true,
                    on_confirm: () async {
                      final navigator = Navigator.of(context);
                      await state.listings.delete(listing.id);
                      navigator.pop();
                    },
                  ),
                  style: TextButton.styleFrom(foregroundColor: scheme.error),
                  child: const Text('Delete listing'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
