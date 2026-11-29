import 'package:flutter/material.dart';

import '../../core/data/models.dart';
import '../../core/data/slots.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/data_loader.dart';
import '../../core/widgets/label_text.dart';
import '../listing/item_form_screen.dart';
import '../listing/my_listing_screen.dart';
import 'slot_tile.dart';

class SlotCellsScreen extends StatelessWidget {
  const SlotCellsScreen({super.key, required this.slot_index});

  final int slot_index;

  String _badge(Listing item) {
    if (item.is_reserved) return 'Reserved';
    switch (item.status) {
      case ListingStatus.active:
        return item.is_swap ? 'Swap' : 'For Sale';
      case ListingStatus.collected:
      case ListingStatus.sold:
        return 'Yours';
    }
  }

  @override
  Widget build(BuildContext context) {
    final slot = Slots.all[slot_index];
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('Slot [$slot_index]')),
      body: DataLoader<Map<int, Listing>>(
        load: () {
          final state = AppScope.read(context);
          return state.listings.own_cells(state.user_id);
        },
        builder: (context, cells) {
          var filled = 0;
          for (var c = 0; c < slot.cell_count; c++) {
            if (cells.containsKey(Slots.cell_key(slot_index, c))) filled++;
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.page_padding,
              4,
              AppTheme.page_padding,
              24,
            ),
            children: [
              LabelText(
                slot.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 2),
              LabelText(
                '$filled of ${slot.cell_count} Cells Filled',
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
                itemCount: slot.cell_count,
                itemBuilder: (context, c) {
                  final item = cells[Slots.cell_key(slot_index, c)];
                  return SlotTile(
                    slot: slot,
                    tag: Slots.cell_tag(slot_index, c),
                    title: slot.series[c],
                    empty: item == null,
                    photo: item?.front_photo,
                    badge: item == null ? null : _badge(item),
                    subtitle: item == null ? 'Empty' : '${item.year}',
                    on_tap: () {
                      if (item == null) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ItemFormScreen(
                              slot_index: slot_index,
                              series_index: c,
                            ),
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
              ),
            ],
          );
        },
      ),
    );
  }
}
