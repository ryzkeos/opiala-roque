import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/data/slots.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/data_loader.dart';
import 'slot_cells_screen.dart';
import 'slot_tile.dart';

class MyCollectionScreen extends StatelessWidget {
  const MyCollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Collection')),
      body: DataLoader<Map<int, Listing>>(
        load: () {
          final state = AppScope.read(context);
          return state.listings.own_cells(state.user_id);
        },
        builder: (context, cells) {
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
              var filled = 0;
              String? photo;
              for (var c = 0; c < slot.cell_count; c++) {
                final item = cells[Slots.cell_key(slot.index, c)];
                if (item == null) continue;
                filled++;
                photo ??= item.front_photo;
              }
              return SlotTile(
                slot: slot,
                empty: filled == 0,
                highlighted: filled == slot.cell_count,
                photo: photo,
                subtitle: '$filled/${slot.cell_count} Filled',
                on_tap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SlotCellsScreen(slot_index: slot.index),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
