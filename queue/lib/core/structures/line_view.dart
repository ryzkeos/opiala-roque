import '../data/models.dart';
import 'line_queue.dart';

class LineSlot {
  const LineSlot({required this.is_me});

  final bool is_me;
}

class LineView {
  LineView._(this.queue);

  factory LineView.from_position({required int length, int? position}) {
    final queue = LineQueue<LineSlot>();
    final mine = position == null || length <= 0
        ? -1
        : position.clamp(1, length).toInt() - 1;
    for (var i = 0; i < length; i++) {
      queue.enqueue(LineSlot(is_me: i == mine));
    }
    return LineView._(queue);
  }

  factory LineView.from_info(LineInfo info) {
    return LineView.from_position(length: info.length, position: info.position);
  }

  final LineQueue<LineSlot> queue;

  int get length => queue.length;

  int get _mine => queue.index_where((slot) => slot.is_me);

  bool get has_me => _mine >= 0;

  int? get position => has_me ? _mine + 1 : null;

  int? get people_ahead => has_me ? _mine : null;

  int get people_behind => has_me ? length - _mine - 1 : 0;

  bool get is_front => has_me && _mine == 0;
}
