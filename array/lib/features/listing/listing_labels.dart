import '../../core/data/models.dart';
import '../../core/widgets/status_chip.dart';

String listing_sub_label(Listing listing) {
  switch (listing.status) {
    case ListingStatus.sold:
      return 'Completed';
    case ListingStatus.collected:
      return 'In your collection';
    case ListingStatus.active:
      return '${listing.buyer_count} ${listing.buyer_count == 1 ? 'buyer' : 'buyers'}';
  }
}

String listing_status_label(Listing listing) {
  switch (listing.status) {
    case ListingStatus.collected:
      return 'Collected';
    case ListingStatus.active:
      return listing.is_swap ? 'For Swap' : 'For Sale';
    case ListingStatus.sold:
      return 'Sold';
  }
}

ChipTone listing_status_tone(Listing listing) {
  switch (listing.status) {
    case ListingStatus.collected:
      return ChipTone.neutral;
    case ListingStatus.active:
      return ChipTone.success;
    case ListingStatus.sold:
      return ChipTone.info;
  }
}
