import 'package:flutter_test/flutter_test.dart';
import 'package:peso_queue/core/data/models.dart';
import 'package:peso_queue/core/structures/line_view.dart';

void main() {
  const item_json = {
    'id': 12,
    'owner_id': 3,
    'owner_name': 'Maria Santos',
    'denomination': 'PHP 500',
    'slot_index': 1,
    'series': 'New Design',
    'year': 1987,
    'condition': 'Uncirculated',
    'price': 4500,
    'offer': 'sale',
    'serial': '',
    'notes': '',
    'is_rare': false,
    'line_length': 2,
    'has_front_photo': true,
    'has_back_photo': false,
  };

  group('models', () {
    test('Item reads every contract field', () {
      final item = Item.from_json(item_json);
      expect(item.id, equals(12));
      expect(item.owner_name, equals('Maria Santos'));
      expect(item.year, equals(1987));
      expect(item.price, equals(4500));
      expect(item.is_swap, isFalse);
      expect(item.has_photo(PhotoSide.front), isTrue);
      expect(item.has_photo(PhotoSide.back), isFalse);
    });

    test('a swap item has no price', () {
      final item = Item.from_json({...item_json, 'offer': 'swap', 'price': 0});
      expect(item.is_swap, isTrue);
      expect(item.price, equals(0));
    });

    test('Entry parses times and statuses, unknown statuses count as closed', () {
      final entry = Entry.from_json({
        'id': 41,
        'item_id': 12,
        'status': 'turn',
        'joined_at': 1764000000000,
        'turn_at': 1764000100000,
        'turn_until': 1764086500000,
      });
      expect(entry.status, equals(EntryStatus.turn));
      expect(entry.turn_until, equals(1764086500000));
      expect(EntryStatus.parse('mystery'), equals(EntryStatus.closed));
      expect(EntryStatus.waiting.is_live, isTrue);
      expect(EntryStatus.availed.is_live, isFalse);
    });

    test('LineInfo reads a null entry and a null position', () {
      final line = LineInfo.from_json({
        'length': 0,
        'my_entry': null,
        'position': null,
        'turn_hours': 24,
      });
      expect(line.my_entry, isNull);
      expect(line.position, isNull);
      expect(line.is_live, isFalse);
    });

    test('LineInfo reads the caller entry', () {
      final line = LineInfo.from_json({
        'length': 3,
        'my_entry': {
          'id': 5,
          'item_id': 12,
          'status': 'waiting',
          'joined_at': 10,
          'turn_at': null,
          'turn_until': null,
        },
        'position': 2,
        'turn_hours': 24,
      });
      expect(line.is_waiting, isTrue);
      expect(line.has_turn, isFalse);
      expect(line.position, equals(2));
    });

    test('MyLine joins the entry fields with the item', () {
      final mine = MyLine.from_json({
        'id': 41,
        'item_id': 12,
        'status': 'waiting',
        'joined_at': 10,
        'turn_at': null,
        'turn_until': null,
        'position': 3,
        'item': item_json,
      });
      expect(mine.entry.id, equals(41));
      expect(mine.position, equals(3));
      expect(mine.item.id, equals(12));
    });

    test('Session reads the token and the user', () {
      final session = Session.from_json({
        'token': 'abc',
        'user': {'id': 1, 'full_name': 'Juan', 'email': 'j@x.com', 'mobile': '0917'},
      });
      expect(session.token, equals('abc'));
      expect(session.user.full_name, equals('Juan'));
    });

    test('slot titles and cells line up', () {
      expect(Slots.titles.length, equals(12));
      expect(Slots.cells.length, equals(12));
    });
  });

  group('LineView', () {
    test('computes position and people ahead from a FIFO queue', () {
      final view = LineView.from_position(length: 5, position: 3);
      expect(view.length, equals(5));
      expect(view.position, equals(3));
      expect(view.people_ahead, equals(2));
      expect(view.people_behind, equals(2));
      expect(view.is_front, isFalse);
    });

    test('the front of the line has nobody ahead', () {
      final view = LineView.from_position(length: 4, position: 1);
      expect(view.is_front, isTrue);
      expect(view.people_ahead, equals(0));
    });

    test('not in line has no position', () {
      final view = LineView.from_position(length: 3);
      expect(view.has_me, isFalse);
      expect(view.position, isNull);
      expect(view.people_ahead, isNull);
      expect(view.people_behind, equals(0));
    });

    test('an empty line has nobody in it', () {
      final view = LineView.from_position(length: 0, position: 1);
      expect(view.length, equals(0));
      expect(view.has_me, isFalse);
    });

    test('a position past the end is held inside the line', () {
      final view = LineView.from_position(length: 2, position: 9);
      expect(view.position, equals(2));
    });
  });
}
