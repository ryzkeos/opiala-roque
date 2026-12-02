import 'package:flutter_test/flutter_test.dart';
import 'package:peso_queue/core/data/models.dart';
import 'package:peso_queue/core/format/line_labels.dart';
import 'package:peso_queue/core/structures/line_view.dart';

void main() {
  test('time left counts hours and minutes', () {
    expect(time_left(150 * 60000, now_millis: 0), '2h 30m left');
    expect(time_left(45 * 60000, now_millis: 0), '45m left');
    expect(time_left(0, now_millis: 1000), 'Expired');
  });

  test('ahead label', () {
    expect(ahead_label(null), '-');
    expect(ahead_label(0), 'You are next');
    expect(ahead_label(1), '1 ahead');
    expect(ahead_label(4), '4 ahead');
  });

  test('line count label', () {
    expect(line_count_label(0), 'No Line');
    expect(line_count_label(1), '1 in Line');
    expect(line_count_label(5), '5 in Line');
  });

  test('status label covers every status', () {
    for (final status in EntryStatus.values) {
      expect(status_label(status), isNotEmpty);
    }
  });

  test('line view counts ahead and behind', () {
    final view = LineView.from_position(length: 5, position: 3);
    expect(view.people_ahead, 2);
    expect(view.people_behind, 2);
    expect(view.position, 3);
    expect(view.is_front, false);
    final none = LineView.from_position(length: 4);
    expect(none.has_me, false);
    expect(none.people_ahead, isNull);
  });
}
