import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/data/slots.dart';
import '../../core/format/format_utils.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/data_loader.dart';
import '../listing/my_listing_screen.dart';
import '../listing/post_item_screen.dart';
import 'slot_tile.dart';

class MyCollectionScreen extends StatelessWidget {
  const MyCollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Collection'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: AppTheme.page_padding),
              child: Text(
                'Bills + Coins',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      body: DataLoader<Map<int, Listing>>(
        load: () {
          final state = AppScope.read(context);
          return state.listings.own_slot_items(state.user_id);
        },
        builder: (context, items) {
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              8,
              AppTheme.page_padding,
              96,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.78,
            ),
            itemCount: Slots.all.length,
            itemBuilder: (context, i) {
              final slot = Slots.all[i];
              final item = items[slot.index];
              return SlotTile(
                slot: slot,
                empty: item == null,
                photo: item?.front_photo,
                badge: item == null
                    ? null
                    : (item.status == ListingStatus.draft
                          ? 'Draft'
                          : (item.is_reserved ? 'Reserved' : 'Yours')),
                subtitle: item == null
                    ? 'empty'
                    : format_compact_php(item.price),
                on_tap: () {
                  if (item == null) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PostItemScreen(initial_slot: slot.index),
                      ),
                    );
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MyListingScreen(listing_id: item.id),
                      ),
                    );
                  }
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PostItemScreen()),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Post item'),
      ),
    );
  }
}
