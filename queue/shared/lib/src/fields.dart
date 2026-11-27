enum FieldKind {
  text,
  multiline,
  password,
  secret,
  username,
  mobile,
  email,
  postal_code,
  money,
  integer,
  date,
  choice,
  boolean,
}

class FieldSpec {
  const FieldSpec(
    this.key,
    this.label, {
    this.kind = FieldKind.text,
    this.required = false,
    this.max_length = 120,
    this.min,
    this.max,
    this.options = const [],
  });
  final String key;
  final String label;
  final FieldKind kind;
  final bool required;
  final int max_length;
  final int? min;
  final int? max;
  final List<String> options;
}

class ValidationError implements Exception {
  ValidationError(this.fields);
  final Map<String, String> fields;
  @override
  String toString() => 'ValidationError($fields)';
}

const MAX_MONEY_CENTAVOS = 100000000000;

final _USERNAME = RegExp(r'^[a-z0-9_.]{4,30}$');
final _MOBILE = RegExp(r'^09\d{9}$');
final _EMAIL = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final _POSTAL = RegExp(r'^\d{4}$');
final _DATE = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _CONTROL = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');

bool is_valid_date(String value) {
  if (!_DATE.hasMatch(value)) return false;
  final parsed = DateTime.tryParse('${value}T00:00:00Z');
  return parsed != null && parsed.toIso8601String().startsWith(value);
}

bool is_secret_kind(FieldKind kind) =>
    kind == FieldKind.password || kind == FieldKind.secret;

bool _is_blank(Object? value) =>
    value == null || (value is String && value.trim().isEmpty);

String? check_field(FieldSpec spec, Object? value) {
  if (_is_blank(value)) {
    return spec.required ? '${spec.label} is required' : null;
  }
  switch (spec.kind) {
    case FieldKind.integer:
    case FieldKind.money:
      if (value is! int) return 'Enter a valid number';
      final low = spec.min ?? 0;
      final high = spec.max ??
          (spec.kind == FieldKind.money ? MAX_MONEY_CENTAVOS : 1000000);
      if (value < low || value > high) {
        if (spec.kind == FieldKind.money) {
          return value < low ? 'Amount is too low' : 'Amount is too high';
        }
        return 'Enter a number from $low to $high';
      }
      return null;
    case FieldKind.boolean:
      return value is bool ? null : 'Choose yes or no';
    default:
      break;
  }
  if (value is! String) return 'Enter a valid value';
  final text = is_secret_kind(spec.kind) ? value : value.trim();
  if (_CONTROL.hasMatch(text)) return 'Remove unsupported characters';
  if (text.length > spec.max_length) {
    return 'Use at most ${spec.max_length} characters';
  }
  switch (spec.kind) {
    case FieldKind.username:
      return _USERNAME.hasMatch(text)
          ? null
          : 'Use 4 to 30 small letters, numbers, dot or underscore';
    case FieldKind.password:
      final is_strong = text.length >= 10 &&
          RegExp('[A-Za-z]').hasMatch(text) &&
          RegExp(r'\d').hasMatch(text);
      return is_strong
          ? null
          : 'Use at least 10 characters with a letter and a number';
    case FieldKind.mobile:
      return _MOBILE.hasMatch(text) ? null : 'Use the format 09XXXXXXXXX';
    case FieldKind.email:
      return _EMAIL.hasMatch(text) ? null : 'Enter a valid email';
    case FieldKind.postal_code:
      return _POSTAL.hasMatch(text) ? null : 'Use 4 digits';
    case FieldKind.date:
      return is_valid_date(text) ? null : 'Use the format YYYY-MM-DD';
    case FieldKind.choice:
      return spec.options.contains(text) ? null : 'Choose from the list';
    default:
      return null;
  }
}

Map<String, Object?> validate_fields(
  List<FieldSpec> specs,
  Map<String, Object?> input,
) {
  final errors = <String, String>{};
  final cleaned = <String, Object?>{};
  for (final spec in specs) {
    final value = input[spec.key];
    final error = check_field(spec, value);
    if (error != null) {
      errors[spec.key] = error;
    } else if (_is_blank(value)) {
      cleaned[spec.key] = null;
    } else if (value is String && !is_secret_kind(spec.kind)) {
      cleaned[spec.key] = value.trim();
    } else {
      cleaned[spec.key] = value;
    }
  }
  if (errors.isNotEmpty) throw ValidationError(errors);
  return cleaned;
}
