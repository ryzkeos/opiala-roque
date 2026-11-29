class QueueEntry {
  const QueueEntry(this.id, this.lane, this.number);
  final int id;
  final String lane;
  final int number;
}

String ticket_label(String lane, int number) =>
    '${lane == 'priority' ? 'P' : 'R'}-${number.toString().padLeft(3, '0')}';

QueueEntry? pick_next_ticket(
  List<QueueEntry> waiting,
  List<String> recent_called_lanes,
  int priority_per_regular,
) {
  List<QueueEntry> lane_of(String lane) =>
      waiting.where((e) => e.lane == lane).toList()
        ..sort((a, b) => a.number.compareTo(b.number));
  final priority = lane_of('priority');
  final regular = lane_of('regular');
  var priority_streak = 0;
  for (final lane in recent_called_lanes) {
    if (lane != 'priority') break;
    priority_streak++;
  }
  if (priority.isNotEmpty &&
      (regular.isEmpty || priority_streak < priority_per_regular)) {
    return priority.first;
  }
  return regular.isNotEmpty ? regular.first : null;
}

List<QueueEntry> serving_order(
  List<QueueEntry> waiting,
  List<String> recent_called_lanes,
  int priority_per_regular,
) {
  final remaining = [...waiting];
  final recent = [...recent_called_lanes];
  final ordered = <QueueEntry>[];
  while (remaining.isNotEmpty) {
    final next = pick_next_ticket(remaining, recent, priority_per_regular);
    if (next == null) break;
    ordered.add(next);
    recent.insert(0, next.lane);
    remaining.remove(next);
  }
  return ordered;
}

int estimate_wait_minutes(
        int people_ahead, int average_minutes, int counters) =>
    (people_ahead * average_minutes / (counters < 1 ? 1 : counters)).ceil();
