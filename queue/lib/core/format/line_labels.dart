import '../data/models.dart';

String time_left(int until_millis, {int? now_millis}) {
  final now = now_millis ?? DateTime.now().millisecondsSinceEpoch;
  final minutes = ((until_millis - now) / 60000).ceil();
  if (minutes <= 0) return 'Expired';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '${rest}m left';
  return '${hours}h ${rest}m left';
}

String ahead_label(int? ahead) {
  if (ahead == null) return '-';
  if (ahead == 0) return 'You are next';
  return ahead == 1 ? '1 ahead' : '$ahead ahead';
}

String status_label(EntryStatus status) {
  switch (status) {
    case EntryStatus.waiting:
      return 'Waiting';
    case EntryStatus.turn:
      return 'Your Turn';
    case EntryStatus.availed:
      return 'Availed';
    case EntryStatus.done:
      return 'Done';
    case EntryStatus.left:
      return 'Left';
    case EntryStatus.expired:
      return 'Expired';
    case EntryStatus.closed:
      return 'Closed';
    case EntryStatus.rejected:
      return 'Not Approved';
  }
}

String line_count_label(int length) {
  if (length == 0) return 'No Line';
  return length == 1 ? '1 in Line' : '$length in Line';
}
