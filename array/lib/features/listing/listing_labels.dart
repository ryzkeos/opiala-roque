import '../../core/data/models.dart';
import '../../core/widgets/status_chip.dart';

String listing_sub_label(Listing listing) {
  switch (listing.status) {
    case ListingStatus.sold:
      return 'Completed';
    case ListingStatus.draft:
      return 'Not posted';
    case ListingStatus.active:
      return '${listing.buyer_count} ${listing.buyer_count == 1 ? 'buyer' : 'buyers'}';
  }
}

String listing_status_label(ListingStatus status) {
  switch (status) {
    case ListingStatus.active:
      return 'Active';
    case ListingStatus.sold:
      return 'Sold';
    case ListingStatus.draft:
      return 'Draft';
  }
}

ChipTone listing_status_tone(ListingStatus status) {
  switch (status) {
    case ListingStatus.active:
      return ChipTone.success;
    case ListingStatus.sold:
      return ChipTone.info;
    case ListingStatus.draft:
      return ChipTone.neutral;
  }
}
