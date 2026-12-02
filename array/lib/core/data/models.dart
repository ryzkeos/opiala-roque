import '../format/format_utils.dart';
import 'slots.dart';

enum ListingStatus { collected, active, sold }

enum ListingOffer { sale, swap }

enum LineStatus {
  waiting,
  turn,
  availed,
  done,
  left,
  expired,
  closed,
  rejected
}

enum OrderStatus { pending, paid, completed, cancelled }

enum ChatTag { inquiry, availed, paid, sold }

int as_int(Object? value) => (value as num?)?.toInt() ?? 0;

String as_text(Object? value) => (value as String?) ?? '';

String? as_text_or_null(Object? value) {
  final text = value as String?;
  return (text == null || text.isEmpty) ? null : text;
}

OrderStatus? as_order_status(Object? value) {
  if (value == null) return null;
  return OrderStatus.values.byName(value as String);
}

class AppUser {
  const AppUser({
    required this.id,
    required this.full_name,
    required this.email,
    required this.mobile,
    this.avatar,
    this.role,
  });

  final int id;
  final String full_name;
  final String email;
  final String mobile;
  final String? avatar;
  final String? role;

  bool get is_admin => role == 'admin';

  factory AppUser.fromMap(Map<String, Object?> map) {
    return AppUser(
      id: as_int(map['id']),
      full_name: as_text(map['full_name']),
      email: as_text(map['email']),
      mobile: as_text(map['mobile']),
      avatar: as_text_or_null(map['avatar']),
      role: as_text_or_null(map['role']),
    );
  }

  AppUser copy_with({String? full_name, String? mobile, String? avatar}) {
    return AppUser(
      id: id,
      full_name: full_name ?? this.full_name,
      email: email,
      mobile: mobile ?? this.mobile,
      avatar: avatar ?? this.avatar,
      role: role,
    );
  }

  AppUser copy_with_avatar(String? avatar) {
    return AppUser(
      id: id,
      full_name: full_name,
      email: email,
      mobile: mobile,
      avatar: avatar,
      role: role,
    );
  }
}

class ListingInput {
  const ListingInput({
    required this.denomination,
    required this.slot_index,
    required this.series_index,
    required this.year,
    required this.series,
    required this.condition,
    required this.price,
    required this.offer,
    required this.serial,
    required this.notes,
    required this.is_rare,
    required this.status,
    required this.front_photo,
    required this.back_photo,
  });

  final String denomination;
  final int slot_index;
  final int series_index;
  final int year;
  final String series;
  final String condition;
  final int price;
  final ListingOffer offer;
  final String serial;
  final String notes;
  final bool is_rare;
  final ListingStatus status;
  final String? front_photo;
  final String? back_photo;
}

class Listing {
  const Listing({
    required this.id,
    required this.seller_id,
    required this.seller_name,
    required this.seller_sales,
    required this.denomination,
    required this.slot_index,
    required this.series_index,
    required this.year,
    required this.series,
    required this.condition,
    required this.price,
    required this.offer,
    required this.serial,
    required this.notes,
    required this.is_rare,
    required this.status,
    required this.views,
    required this.saved_count,
    required this.buyer_count,
    required this.front_photo,
    required this.back_photo,
    required this.reserved_by,
    this.seller_avatar,
  });

  final int id;
  final int seller_id;
  final String seller_name;
  final int seller_sales;
  final String denomination;
  final int slot_index;
  final int series_index;
  final int year;
  final String series;
  final String condition;
  final int price;
  final ListingOffer offer;
  final String serial;
  final String notes;
  final bool is_rare;
  final ListingStatus status;
  final int views;
  final int saved_count;
  final int buyer_count;
  final String? front_photo;
  final String? back_photo;
  final int? reserved_by;
  final String? seller_avatar;

  bool get is_reserved => reserved_by != null;

  bool reserved_for_other(int user_id) =>
      reserved_by != null && reserved_by != user_id;

  bool get is_swap => offer == ListingOffer.swap;

  String get title => '$year $series';

  String get headline => '${title_case(denomination)} - $year $series';

  String get price_text => is_swap ? 'For Swap' : format_php(price);

  factory Listing.fromMap(Map<String, Object?> map) {
    return Listing(
      id: as_int(map['id']),
      seller_id: as_int(map['seller_id']),
      seller_name: as_text(map['seller_name']),
      seller_sales: as_int(map['seller_sales']),
      denomination: as_text(map['denomination']),
      slot_index: as_int(map['slot_index']),
      series_index: as_int(map['series_index']),
      year: as_int(map['year']),
      series: as_text(map['series']),
      condition: as_text(map['item_condition']),
      price: as_int(map['price']),
      offer: ListingOffer.values.byName(as_text(map['offer'])),
      serial: as_text(map['serial']),
      notes: as_text(map['notes']),
      is_rare: as_int(map['is_rare']) == 1,
      status: ListingStatus.values.byName(as_text(map['status'])),
      views: as_int(map['views']),
      saved_count: as_int(map['saved_count']),
      buyer_count: as_int(map['buyer_count']),
      front_photo: map['front_photo'] as String?,
      back_photo: map['back_photo'] as String?,
      reserved_by:
          map['reserved_by'] == null ? null : as_int(map['reserved_by']),
      seller_avatar: as_text_or_null(map['seller_avatar']),
    );
  }
}

class ShopStats {
  const ShopStats({
    required this.collected,
    required this.active,
    required this.sold,
    required this.interested,
    required this.sales_total,
    required this.pending_orders,
  });

  final int collected;
  final int active;
  final int sold;
  final int interested;
  final int sales_total;
  final int pending_orders;
}

class ChatThread {
  const ChatThread({
    required this.id,
    required this.listing_id,
    required this.other_name,
    required this.label,
    required this.denomination,
    required this.photo,
    required this.last_message,
    required this.last_at,
    required this.unread,
    required this.tag,
    required this.as_seller,
    this.other_avatar,
  });

  final int id;
  final int listing_id;
  final String other_name;
  final String label;
  final String denomination;
  final String? photo;
  final String last_message;
  final int last_at;
  final bool unread;
  final ChatTag tag;
  final bool as_seller;
  final String? other_avatar;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sender_id,
    required this.body,
    required this.photo,
    required this.created_at,
  });

  final int id;
  final int sender_id;
  final String body;
  final String? photo;
  final int created_at;

  factory ChatMessage.fromMap(Map<String, Object?> map) {
    return ChatMessage(
      id: as_int(map['id']),
      sender_id: as_int(map['sender_id']),
      body: as_text(map['body']),
      photo: map['photo'] as String?,
      created_at: as_int(map['created_at']),
    );
  }
}

class ThreadInfo {
  const ThreadInfo({
    required this.id,
    required this.listing_id,
    required this.buyer_id,
    required this.seller_id,
    required this.buyer_name,
    required this.seller_name,
    required this.label,
    required this.denomination,
    required this.price,
    required this.photo,
    required this.listing_status,
    required this.order_status,
    required this.offer,
    this.buyer_avatar,
    this.seller_avatar,
  });

  final int id;
  final int listing_id;
  final int buyer_id;
  final int seller_id;
  final String buyer_name;
  final String seller_name;
  final String label;
  final String denomination;
  final int price;
  final String? photo;
  final ListingStatus listing_status;
  final OrderStatus? order_status;
  final ListingOffer offer;
  final String? buyer_avatar;
  final String? seller_avatar;
}

class BuyerEntry {
  const BuyerEntry({
    required this.thread_id,
    required this.buyer_id,
    required this.name,
    required this.created_at,
    required this.order_status,
    this.avatar,
  });

  final int thread_id;
  final int buyer_id;
  final String name;
  final int created_at;
  final OrderStatus? order_status;
  final String? avatar;
}

class OrderEntry {
  const OrderEntry({
    required this.order_id,
    required this.listing_id,
    required this.thread_id,
    required this.label,
    required this.denomination,
    required this.price,
    required this.photo,
    required this.status,
    required this.person_name,
    required this.created_at,
    this.person_avatar,
  });

  final int order_id;
  final int listing_id;
  final int? thread_id;
  final String label;
  final String denomination;
  final int price;
  final String? photo;
  final OrderStatus status;
  final String person_name;
  final int created_at;
  final String? person_avatar;
}

class LineEntry {
  const LineEntry({
    required this.seq,
    required this.listing_id,
    required this.user_id,
    required this.status,
    required this.joined_at,
    required this.turn_at,
    required this.turn_until,
  });

  final int seq;
  final int listing_id;
  final int user_id;
  final LineStatus status;
  final int joined_at;
  final int? turn_at;
  final int? turn_until;

  bool get is_live => status == LineStatus.waiting || status == LineStatus.turn;

  factory LineEntry.fromMap(Map<String, Object?> map) {
    return LineEntry(
      seq: as_int(map['seq']),
      listing_id: as_int(map['listing_id']),
      user_id: as_int(map['user_id']),
      status: LineStatus.values.byName(as_text(map['status'])),
      joined_at: as_int(map['joined_at']),
      turn_at: map['turn_at'] == null ? null : as_int(map['turn_at']),
      turn_until: map['turn_until'] == null ? null : as_int(map['turn_until']),
    );
  }
}

class SlotCount {
  const SlotCount({
    required this.slot_index,
    required this.denomination,
    required this.cell_count,
    required this.filled,
    required this.listed,
  });

  final int slot_index;
  final String denomination;
  final int cell_count;
  final int filled;
  final int listed;
}

class CollectionCounts {
  const CollectionCounts({
    required this.filled_cells,
    required this.total_cells,
    required this.collected,
    required this.listed,
    required this.sold,
    required this.rare,
    required this.slots,
  });

  final int filled_cells;
  final int total_cells;
  final int collected;
  final int listed;
  final int sold;
  final int rare;
  final List<SlotCount> slots;

  factory CollectionCounts.from_listings(List<Listing> listings) {
    final filled_per_slot = List<int>.filled(Slots.all.length, 0);
    final listed_per_slot = List<int>.filled(Slots.all.length, 0);
    var filled_cells = 0;
    var collected = 0;
    var listed = 0;
    var sold = 0;
    var rare = 0;
    for (final item in listings) {
      if (item.status == ListingStatus.sold) {
        sold++;
        continue;
      }
      filled_cells++;
      if (item.is_rare) rare++;
      if (item.status == ListingStatus.active) {
        listed++;
      } else {
        collected++;
      }
      if (item.slot_index >= 0 && item.slot_index < Slots.all.length) {
        filled_per_slot[item.slot_index]++;
        if (item.status == ListingStatus.active) {
          listed_per_slot[item.slot_index]++;
        }
      }
    }
    return CollectionCounts(
      filled_cells: filled_cells,
      total_cells: Slots.total_cells,
      collected: collected,
      listed: listed,
      sold: sold,
      rare: rare,
      slots: [
        for (final slot in Slots.all)
          SlotCount(
            slot_index: slot.index,
            denomination: slot.label,
            cell_count: slot.cell_count,
            filled: filled_per_slot[slot.index],
            listed: listed_per_slot[slot.index],
          ),
      ],
    );
  }
}
