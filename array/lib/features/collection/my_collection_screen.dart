import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/data/slots.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/label_text.dart';
import 'slot_cells_screen.dart';
import 'slot_tile.dart';

class MyCollectionScreen extends StatelessWidget {
  const MyCollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('My Collection')),
      body: DataLoader<Map<int, Listing>>(
        load: () {
          final state = AppScope.read(context);
          return state.listings.own_cells(state.user_id);
        },
        builder: (context, cells) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              4,
              AppTheme.page_padding,
              24,
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: LabelText(
                      '${cells.length} of ${Slots.total_cells} Cells Filled',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Each cell holds one item. Tap a slot to fill its cells.',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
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
              ),
            ],
          );
        },
      ),
    );
  }
}
