int as_int(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

String as_text(Object? value) {
  if (value is String) return value;
  if (value == null) return '';
  return value.toString();
}

bool as_bool(Object? value) => value == true || value == 1;

Map<String, dynamic> as_map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Object?> as_list(Object? value) => value is List ? value : const [];

class AppUser {
  const AppUser({
    required this.id,
    required this.full_name,
    required this.email,
    required this.mobile,
    this.avatar,
    this.has_avatar = false,
  });

  factory AppUser.from_json(Object? raw) {
    final map = as_map(raw);
    final avatar = map['avatar'];
    return AppUser(
      id: as_int(map['id']),
      full_name: as_text(map['full_name']),
      email: as_text(map['email']),
      mobile: as_text(map['mobile']),
      avatar: avatar is String && avatar.isNotEmpty ? avatar : null,
      has_avatar: map['has_avatar'] == true,
    );
  }

  final int id;
  final String full_name;
  final String email;
  final String mobile;
  final String? avatar;
  final bool has_avatar;
}
