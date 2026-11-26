import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/theme/app_theme.dart';
import 'slot_screen.dart';
import 'slot_tile.dart';

class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final slots = MockData.slots;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Collection'),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.filter_alt_outlined)),
          const SizedBox(width: 6),
        ],
      ),
      body: GridView.builder(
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
        itemCount: slots.length,
        itemBuilder: (context, i) {
          final slot = slots[i];
          final none = slot.market_count == 0;
          return SlotTile(
            slot: slot,
            empty: none,
            highlighted: slot.index == 1,
            subtitle: none ? 'no listing' : '${slot.market_count} listings',
            on_tap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SlotScreen(slot: slot)),
            ),
          );
        },
      ),
    );
  }
}
