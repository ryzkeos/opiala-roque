import '../format/format_utils.dart';

int _as_int(Object? value) => value is num ? value.toInt() : 0;

double _as_double(Object? value) => value is num ? value.toDouble() : 0;

String _as_text(Object? value) => value is String ? value : '';

class AppUser {
  const AppUser({
    required this.id,
    required this.full_name,
    required this.email,
    required this.mobile,
    this.avatar,
    this.has_avatar = false,
  });

  final int id;
  final String full_name;
  final String email;
  final String mobile;
  final String? avatar;
  final bool has_avatar;

  factory AppUser.from_json(Map<String, dynamic> json) {
    final avatar = json['avatar'];
    return AppUser(
      id: _as_int(json['id']),
      full_name: _as_text(json['full_name']),
      email: _as_text(json['email']),
      mobile: _as_text(json['mobile']),
      avatar: avatar is String && avatar.isNotEmpty ? avatar : null,
      has_avatar: json['has_avatar'] == true,
    );
  }
}

class MyPlace {
  const MyPlace({
    required this.lat,
    required this.lng,
    required this.label,
    required this.updated_at,
  });

  final double lat;
  final double lng;
  final String label;
  final int updated_at;

  factory MyPlace.from_json(Map<String, dynamic> json) {
    return MyPlace(
      lat: _as_double(json['lat']),
      lng: _as_double(json['lng']),
      label: _as_text(json['label']),
      updated_at: _as_int(json['updated_at']),
    );
  }
}

class SellerPlace {
  const SellerPlace({
    required this.owner_id,
    required this.owner_name,
    required this.lat,
    required this.lng,
    required this.label,
    required this.item_count,
    required this.updated_at,
  });

  final int owner_id;
  final String owner_name;
  final double lat;
  final double lng;
  final String label;
  final int item_count;
  final int updated_at;

  String get place_text => label.isEmpty ? 'Meeting Point' : label;

  factory SellerPlace.from_json(Map<String, dynamic> json) {
    return SellerPlace(
      owner_id: _as_int(json['owner_id']),
      owner_name: _as_text(json['owner_name']),
      lat: _as_double(json['lat']),
      lng: _as_double(json['lng']),
      label: _as_text(json['label']),
      item_count: _as_int(json['item_count']),
      updated_at: _as_int(json['updated_at']),
    );
  }
}

class PlaceItem {
  const PlaceItem({
    required this.id,
    required this.denomination,
    required this.series,
    required this.year,
    required this.condition,
    required this.price,
    required this.offer,
    required this.is_rare,
    required this.line_length,
  });

  final int id;
  final String denomination;
  final String series;
  final int year;
  final String condition;
  final int price;
  final String offer;
  final bool is_rare;
  final int line_length;

  bool get is_swap => offer == 'swap' || price <= 0;

  String get price_text => format_price(price);

  String get headline => '${title_case(denomination)} - $series $year';

  factory PlaceItem.from_json(Map<String, dynamic> json) {
    return PlaceItem(
      id: _as_int(json['id']),
      denomination: _as_text(json['denomination']),
      series: _as_text(json['series']),
      year: _as_int(json['year']),
      condition: _as_text(json['condition']),
      price: _as_int(json['price']),
      offer: _as_text(json['offer']),
      is_rare: json['is_rare'] == true,
      line_length: _as_int(json['line_length']),
    );
  }
}
