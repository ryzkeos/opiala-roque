import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../listing/post_item_screen.dart';
import 'my_slot_screen.dart';
import 'slot_tile.dart';

class MyCollectionScreen extends StatelessWidget {
  const MyCollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final slots = MockData.slots;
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
      body: GridView.builder(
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
        itemCount: slots.length,
        itemBuilder: (context, i) {
          final slot = slots[i];
          final count = state.count_in_slot(slot.index);
          final none = count == 0;
          return SlotTile(
            slot: slot,
            empty: none,
            highlighted: slot.index == 1,
            subtitle: none ? 'empty' : '$count ${count == 1 ? 'item' : 'items'}',
            on_tap: () {
              if (none) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PostItemScreen(initial_slot: slot.index),
                  ),
                );
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => MySlotScreen(slot: slot)),
                );
              }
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
