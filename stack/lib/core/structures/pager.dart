class Pager {
  Pager({required int total, required this.page_size, required int page})
    : total = total < 0 ? 0 : total,
      assert(page_size > 0),
      page = _clamp(page, total < 0 ? 0 : total, page_size);

  final int total;
  final int page_size;
  final int page;

  static int _clamp(int page, int total, int page_size) {
    final count = total == 0 ? 1 : (total + page_size - 1) ~/ page_size;
    if (page < 1) return 1;
    if (page > count) return count;
    return page;
  }

  int get page_count => total == 0 ? 1 : (total + page_size - 1) ~/ page_size;

  int get offset => (page - 1) * page_size;

  int get first_number => total == 0 ? 0 : offset + 1;

  int get last_number {
    final end = offset + page_size;
    return end > total ? total : end;
  }

  bool get has_previous => page > 1;

  bool get has_next => page < page_count;

  List<int?> window({int radius = 1}) {
    final last = page_count;
    final shown = <int>{1, last};
    for (var i = page - radius; i <= page + radius; i++) {
      if (i >= 1 && i <= last) shown.add(i);
    }
    final sorted = shown.toList()..sort();
    final result = <int?>[];
    for (var i = 0; i < sorted.length; i++) {
      if (i > 0) {
        final gap = sorted[i] - sorted[i - 1];
        if (gap == 2) {
          result.add(sorted[i] - 1);
        } else if (gap > 2) {
          result.add(null);
        }
      }
      result.add(sorted[i]);
    }
    return result;
  }
}
