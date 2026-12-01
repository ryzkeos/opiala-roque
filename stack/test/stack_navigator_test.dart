import 'package:flutter_test/flutter_test.dart';
import 'package:peso_stack/core/navigation/stack_frame.dart';
import 'package:peso_stack/core/navigation/stack_navigator.dart';

void main() {
  test('it starts on the collectors frame', () {
    final nav = StackNavigator();
    expect(nav.top, isA<CollectorsFrame>());
    expect(nav.depth, 1);
    expect(nav.can_go_back, isFalse);
  });

  test('open pushes and back pops one frame at a time', () {
    final nav = StackNavigator()
      ..open(const CollectorFrame(user_id: 1, label: 'A'))
      ..open(const SlotFrame(user_id: 1, slot_index: 2, label: 'PHP 500'));
    expect(nav.depth, 3);
    expect(nav.top, isA<SlotFrame>());
    expect(nav.back(), isTrue);
    expect(nav.top, isA<CollectorFrame>());
    expect(nav.back(), isTrue);
    expect(nav.back(), isFalse);
    expect(nav.depth, 1);
  });

  test('opening the same frame twice in a row pushes it once', () {
    final nav = StackNavigator()
      ..open(const CollectorFrame(user_id: 1))
      ..open(const CollectorFrame(user_id: 1, label: 'Other label'));
    expect(nav.depth, 2);
    nav.open(const CollectorFrame(user_id: 2));
    expect(nav.depth, 3);
  });

  test('replace_top keeps the depth and back returns to the same page', () {
    final nav = StackNavigator()
      ..replace_top(const CollectorsFrame(page: 3))
      ..open(const CollectorFrame(user_id: 5));
    expect(nav.depth, 2);
    nav.back();
    final top = nav.top as CollectorsFrame;
    expect(top.page, 3);
  });

  test('frames list runs from the top down', () {
    final nav = StackNavigator()
      ..open(const CollectorFrame(user_id: 1))
      ..open(const ItemFrame(item_id: 9));
    expect(nav.frames.map((frame) => frame.kind), ['item', 'collector', 'collectors']);
  });

  test('pop_to returns down to the chosen frame', () {
    final nav = StackNavigator()
      ..open(const CollectorFrame(user_id: 1))
      ..open(const SlotFrame(user_id: 1, slot_index: 0))
      ..open(const ItemFrame(item_id: 4));
    final target = nav.frames[2];
    nav.pop_to(target);
    expect(nav.depth, 2);
    expect(identical(nav.top, target), isTrue);
  });

  test('reset goes back to a single collectors frame', () {
    final nav = StackNavigator()
      ..open(const CollectorFrame(user_id: 1))
      ..reset();
    expect(nav.depth, 1);
    expect(nav.top, isA<CollectorsFrame>());
  });

  test('listeners hear about every change', () {
    final nav = StackNavigator();
    var calls = 0;
    nav.addListener(() => calls++);
    nav.open(const CollectorFrame(user_id: 1));
    nav.open(const CollectorFrame(user_id: 1));
    nav.back();
    nav.back();
    expect(calls, 2);
  });

  test('recently viewed keeps the newest on top without duplicates', () {
    final nav = StackNavigator()
      ..viewed(const RecentItem(item_id: 1, label: 'one', owner_name: 'A'))
      ..viewed(const RecentItem(item_id: 2, label: 'two', owner_name: 'A'))
      ..viewed(const RecentItem(item_id: 1, label: 'one', owner_name: 'A'));
    expect(nav.recent.map((entry) => entry.item_id), [1, 2]);
  });

  test('recently viewed drops the oldest past the limit and can be cleared', () {
    final nav = StackNavigator();
    for (var i = 1; i <= StackNavigator.recent_limit + 5; i++) {
      nav.viewed(RecentItem(item_id: i, label: '$i', owner_name: 'A'));
    }
    expect(nav.recent.length, StackNavigator.recent_limit);
    expect(nav.recent.first.item_id, StackNavigator.recent_limit + 5);
    expect(nav.recent.last.item_id, 6);
    nav.clear_recent();
    expect(nav.recent, isEmpty);
  });
}
