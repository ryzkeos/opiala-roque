const _MINOR_WORDS = {
  'to',
  'of',
  'for',
  'and',
  'or',
  'a',
  'an',
  'the',
  'at',
  'in',
  'on',
  'by',
  'with',
};
const _PHRASAL_ENDINGS = {
  'check in',
  'check out',
  'log in',
  'log out',
  'sign in',
  'sign up',
  'turn on',
  'turn off',
  'turn in',
};

String _capitalize(String word) {
  final index = word.indexOf(RegExp('[A-Za-z]'));
  if (index < 0) return word;
  return word.substring(0, index) +
      word[index].toUpperCase() +
      word.substring(index + 1);
}

String format_text(String value) {
  final text = value.trim();
  if (text.isEmpty) return text;
  final sentences =
      text.split(RegExp(r'(?<=[.!?])\s+')).where((s) => s.isNotEmpty).toList();
  if (sentences.length >= 3) return sentences.map(_capitalize).join(' ');
  final words = text.split(' ');
  return [
    for (var i = 0; i < words.length; i++)
      if (i > 0 &&
          _MINOR_WORDS.contains(words[i].toLowerCase()) &&
          !_PHRASAL_ENDINGS
              .contains('${words[i - 1]} ${words[i]}'.toLowerCase()))
        words[i] == words[i].toUpperCase() && words[i].length > 1
            ? words[i]
            : words[i].toLowerCase()
      else
        _capitalize(words[i]),
  ].join(' ');
}

String label_of(String? code) {
  if (code == null || code.isEmpty) return 'Not Set';
  if (code == 'gcash') return 'GCash';
  if (const {'ii', 'iii', 'iv'}.contains(code)) return code.toUpperCase();
  return format_text(code.replaceAll('_', ' '));
}

String _group(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String format_money(Object? centavos) {
  if (centavos is! int) return 'Not Set';
  final absolute = centavos.abs();
  final sign = centavos < 0 ? '-' : '';
  final cents = (absolute % 100).toString().padLeft(2, '0');
  return '$sign₱${_group((absolute ~/ 100).toString())}.$cents';
}

int? parse_money(String input) {
  final text = input.replaceAll(',', '').replaceAll('₱', '').trim();
  final match = RegExp(r'^(\d{1,10})(?:\.(\d{1,2}))?$').firstMatch(text);
  if (match == null) return null;
  final cents = (match.group(2) ?? '').padRight(2, '0');
  return int.parse(match.group(1)!) * 100 + int.parse(cents);
}

String money_input(int centavos) =>
    '${centavos ~/ 100}.${(centavos % 100).toString().padLeft(2, '0')}';

const SHORT_MONTHS = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String format_date(Object? value) {
  if (value is! String) return 'Not Set';
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return 'Not Set';
  final date = value.length > 10 ? parsed.toLocal() : parsed;
  return '${SHORT_MONTHS[date.month - 1]} ${date.day}, ${date.year}';
}

String format_date_time(Object? value) {
  if (value is! String) return 'Not Set';
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return 'Not Set';
  final date = parsed.toLocal();
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  return '${format_date(value)} $hour:$minute ${date.hour < 12 ? 'AM' : 'PM'}';
}

String iso_day(DateTime date) => date.toIso8601String().substring(0, 10);

String service_day(DateTime now_utc, int offset_minutes) =>
    iso_day(now_utc.toUtc().add(Duration(minutes: offset_minutes)));

String full_name(Map<String, Object?> user) {
  final suffix = user['suffix'] as String?;
  return [
    user['first_name'],
    user['middle_name'],
    user['last_name'],
    if (suffix != null && suffix != 'none') label_of(suffix),
  ].where((part) => part != null && '$part'.isNotEmpty).join(' ');
}

const LONG_MONTHS = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const SHORT_WEEKDAYS = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];
const _LONG_WEEKDAYS = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

String day_label(DateTime day) =>
    '${_LONG_WEEKDAYS[day.weekday % 7]}, ${LONG_MONTHS[day.month - 1]} '
    '${day.day}, ${day.year}';

int days_in_month(int year, int month) => DateTime.utc(year, month + 1, 0).day;

DateTime add_months(DateTime day, int months) {
  final first = DateTime.utc(day.year, day.month + months);
  final last_day = days_in_month(first.year, first.month);
  return DateTime.utc(
      first.year, first.month, day.day > last_day ? last_day : day.day);
}

List<DateTime> month_grid(int year, int month) {
  final first = DateTime.utc(year, month);
  return [
    for (var i = 0; i < 42; i++)
      DateTime.utc(year, month, 1 - first.weekday % 7 + i),
  ];
}

(int, int)? parse_time(String? value) {
  final match = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(value ?? '');
  if (match == null) return null;
  return (int.parse(match.group(1)!), int.parse(match.group(2)!));
}

String to_24_hour(int hour_12, int minute, bool is_pm) {
  final hour = hour_12 % 12 + (is_pm ? 12 : 0);
  return '${hour.toString().padLeft(2, '0')}:'
      '${minute.toString().padLeft(2, '0')}';
}

String format_time(String? value) {
  final time = parse_time(value);
  if (time == null) return 'Not Set';
  final (hour, minute) = time;
  final hour_12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$hour_12:${minute.toString().padLeft(2, '0')} '
      '${hour < 12 ? 'AM' : 'PM'}';
}
