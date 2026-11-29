import 'package:flutter/material.dart';

import '../../core/data/slots.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/data_loader.dart';
import 'slot_screen.dart';
import 'slot_tile.dart';

class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Browse by Slot')),
      body: DataLoader<Map<int, int>>(
        load: () {
          final state = AppScope.read(context);
          return state.listings.market_slot_counts(state.user_id);
        },
        builder: (context, counts) {
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              8,
              AppTheme.page_padding,
              24,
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
              final count = counts[slot.index] ?? 0;
              return SlotTile(
                slot: slot,
                empty: count == 0,
                subtitle: count == 0
                    ? 'No Listing'
                    : '$count ${count == 1 ? 'Listing' : 'Listings'}',
                on_tap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => SlotScreen(slot: slot)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
