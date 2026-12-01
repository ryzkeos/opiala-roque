import 'package:flutter/material.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import 'status_chip.dart';

class ReservedChip extends StatelessWidget {
  const ReservedChip({super.key, required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    if (!listing.is_reserved || listing.status == ListingStatus.sold) {
      return const SizedBox.shrink();
    }
    final mine = listing.reserved_by == AppScope.of(context).user_id;
    if (mine) {
      return Icon(
        Icons.shopping_cart_rounded,
        size: 20,
        color: Theme.of(context).colorScheme.primary,
      );
    }
    return StatusChip(label: 'Reserved', tone: ChipTone.warning);
  }
}
