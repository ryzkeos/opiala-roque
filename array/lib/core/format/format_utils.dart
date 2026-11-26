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
