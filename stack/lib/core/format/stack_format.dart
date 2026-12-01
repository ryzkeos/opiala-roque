import 'format_utils.dart';

const List<String> _long_months = [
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

String date_full(int millis) {
  if (millis <= 0) return '-';
  final date = DateTime.fromMillisecondsSinceEpoch(millis);
  return '${_long_months[date.month - 1]} ${date.day}, ${date.year}';
}

String or_dash(String value) => value.trim().isEmpty ? '-' : value.trim();

String count_label(int value, String one, String many) =>
    '$value ${value == 1 ? one : many}';

String cells_label(int filled, int total) => '$filled of $total cells';

String denomination_title(String value) => title_case(value);
