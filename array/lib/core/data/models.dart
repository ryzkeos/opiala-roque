enum UserRole { buyer, seller }

enum ListingStatus { active, sold, draft }

enum ChatTag { inquiry, paid, sold }

enum BuyerStatus { paid, pending, chatting }

enum PurchaseStatus { to_pay, shipped, completed }

class CollectionSlot {
  const CollectionSlot({
    required this.index,
    required this.label,
    required this.market_count,
    required this.my_count,
  });

  final int index;
  final String label;
  final int market_count;
  final int my_count;

  bool get is_coin => label.contains('coin');
}

class Listing {
  Listing({
    required this.id,
    required this.title,
    required this.denomination,
    required this.series,
    required this.year,
    required this.condition,
    required this.price,
    required this.seller_name,
    required this.slot_index,
    this.is_rare = false,
    this.status = ListingStatus.active,
    this.buyer_count = 0,
    this.views = 0,
    this.saved = 0,
    this.serial = '',
    this.notes = '',
    this.verified_seller = true,
    this.seller_sales = 0,
  });

  final String id;
  final String title;
  final String denomination;
  final String series;
  final int year;
  final String condition;
  final String seller_name;
  final int slot_index;
  final bool is_rare;
  final int views;
  final int saved;
  final String serial;
  final String notes;
  final bool verified_seller;
  final int seller_sales;
  ListingStatus status;
  int buyer_count;
  int price;

  String get headline => '$denomination - $title';
}

class ChatThread {
  const ChatThread({
    required this.id,
    required this.person_name,
    required this.item_label,
    required this.last_message,
    required this.time_label,
    required this.tag,
    this.unread = false,
  });

  final String id;
  final String person_name;
  final String item_label;
  final String last_message;
  final String time_label;
  final ChatTag tag;
  final bool unread;
}

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.from_me,
    this.is_photo = false,
  });

  final String text;
  final bool from_me;
  final bool is_photo;
}

class BuyerEntry {
  const BuyerEntry({
    required this.name,
    required this.date_label,
    required this.status,
  });

  final String name;
  final String date_label;
  final BuyerStatus status;
}

class PurchaseEntry {
  const PurchaseEntry({
    required this.label,
    required this.price,
    required this.status,
  });

  final String label;
  final int price;
  final PurchaseStatus status;
}
