import 'package:flutter_test/flutter_test.dart';
import 'package:peso_stack/core/structures/pager.dart';

void main() {
  test('page count rounds up', () {
    expect(Pager(total: 38, page_size: 10, page: 1).page_count, 4);
    expect(Pager(total: 40, page_size: 10, page: 1).page_count, 4);
    expect(Pager(total: 41, page_size: 10, page: 1).page_count, 5);
  });

  test('an empty list has one page and no range', () {
    final pager = Pager(total: 0, page_size: 10, page: 1);
    expect(pager.page_count, 1);
    expect(pager.first_number, 0);
    expect(pager.last_number, 0);
    expect(pager.window(), [1]);
  });

  test('range and offset follow the page', () {
    final pager = Pager(total: 38, page_size: 10, page: 3);
    expect(pager.offset, 20);
    expect(pager.first_number, 21);
    expect(pager.last_number, 30);
    final last = Pager(total: 38, page_size: 10, page: 4);
    expect(last.offset, 30);
    expect(last.last_number, 38);
  });

  test('the page is clamped into range', () {
    expect(Pager(total: 38, page_size: 10, page: 99).page, 4);
    expect(Pager(total: 38, page_size: 10, page: -3).page, 1);
    expect(Pager(total: 0, page_size: 10, page: 5).page, 1);
  });

  test('previous and next flags', () {
    final first = Pager(total: 38, page_size: 10, page: 1);
    expect(first.has_previous, isFalse);
    expect(first.has_next, isTrue);
    final last = Pager(total: 38, page_size: 10, page: 4);
    expect(last.has_previous, isTrue);
    expect(last.has_next, isFalse);
  });

  test('the window keeps first and last and marks gaps with null', () {
    expect(Pager(total: 200, page_size: 10, page: 1).window(), [1, 2, null, 20]);
    expect(
      Pager(total: 200, page_size: 10, page: 10).window(),
      [1, null, 9, 10, 11, null, 20],
    );
    expect(Pager(total: 200, page_size: 10, page: 20).window(), [1, null, 19, 20]);
  });

  test('a one page gap is filled with its number', () {
    expect(Pager(total: 60, page_size: 10, page: 4).window(), [1, 2, 3, 4, 5, 6]);
    expect(Pager(total: 50, page_size: 10, page: 3).window(), [1, 2, 3, 4, 5]);
  });
}
