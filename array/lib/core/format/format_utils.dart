const List<String> _months = [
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

const List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String format_php(int amount) {
  final digits = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) buffer.write(',');
  }
  return 'PHP ${buffer.toString()}';
}

String format_compact_php(int amount) {
  if (amount >= 1000) {
    final value = amount / 1000;
    final text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return 'PHP ${text}k';
  }
  return 'PHP $amount';
}

String short_name(String full_name) {
  final parts = full_name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'User';
  if (parts.length == 1) return parts.first;
  return '${parts.first} ${parts.last[0].toUpperCase()}.';
}

String date_label(int millis) {
  final date = DateTime.fromMillisecondsSinceEpoch(millis);
  return '${_months[date.month - 1]} ${date.day}';
}

String time_label(int millis) {
  final then = DateTime.fromMillisecondsSinceEpoch(millis);
  final now = DateTime.now();
  final diff = now.difference(then);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(then.year, then.month, then.day);
  final days = today.difference(day).inDays;
  if (days <= 0) return '${diff.inHours}h';
  if (days == 1) return 'Yesterday';
  if (days < 7) return _weekdays[then.weekday - 1];
  return date_label(millis);
}
