import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/photo_box.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/status_chip.dart';
import '../collection/my_slot_screen.dart';
import 'item_buyers_screen.dart';

class MyListingScreen extends StatelessWidget {
  const MyListingScreen({super.key, required this.listing_id});

  final String listing_id;

  Future<void> _edit_price(BuildContext context, Listing listing) async {
    final state = AppScope.of(context);
    final controller = TextEditingController(text: '${listing.price}');
    final value = await showDialog<int>(
      context: context,
      builder: (dialog_context) => AlertDialog(
        title: const Text('Edit price'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(prefixText: 'PHP '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog_context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.of(dialog_context)
                .pop(int.tryParse(controller.text.replaceAll(',', ''))),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value != null && value > 0) state.update_price(listing.id, value);
  }

  Future<void> _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String action,
    required VoidCallback on_confirm,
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
    if (ok == true) on_confirm();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final listing = state.find_listing(listing_id);
    if (listing == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My listing')),
        body: const Center(child: Text('Listing not found.')),
      );
    }
    final color = AppColors.for_denomination(listing.denomination);
    final sold = listing.status == ListingStatus.sold;
    final rows = <MapEntry<String, String>>[
      MapEntry('Denomination', listing.denomination),
      MapEntry('Year released', '${listing.year}'),
      MapEntry('Condition', listing.condition),
      MapEntry('Array slot', '[${listing.slot_index}]'),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('My listing'),
        actions: [
          IconButton(
            onPressed: sold ? null : () => _edit_price(context, listing),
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
            label: 'Front / back',
          ),
          const SizedBox(height: 14),
          Text(
            '${listing.denomination} - ${listing.year} ${listing.series}',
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
              StatusChip(
                label: listing_status_label(listing.status),
                tone: listing_status_tone(listing.status),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: StatTile(value: '${listing.views}', label: 'Views')),
              const SizedBox(width: 10),
              Expanded(child: StatTile(value: '${listing.saved}', label: 'Saved')),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: '${listing.buyer_count}',
                  label: 'Buyers',
                  highlight: true,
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
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ItemBuyersScreen(listing: listing)),
            ),
            icon: const Icon(Icons.groups_2_outlined),
            label: Text('View buyers (${listing.buyer_count})'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: sold ? null : () => _edit_price(context, listing),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit price'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: sold
                      ? null
                      : () => _confirm(
                            context,
                            title: 'Mark as sold?',
                            body: 'This listing will be closed to new buyers.',
                            action: 'Mark sold',
                            on_confirm: () => state.mark_sold(listing.id),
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
              onPressed: () => _confirm(
                context,
                title: 'Delete listing?',
                body: 'This cannot be undone.',
                action: 'Delete',
                destructive: true,
                on_confirm: () {
                  state.remove_listing(listing.id);
                  Navigator.of(context).pop();
                },
              ),
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              child: const Text('Delete listing'),
            ),
          ),
        ],
      ),
    );
  }
}
