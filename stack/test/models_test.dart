import 'package:flutter_test/flutter_test.dart';
import 'package:peso_stack/core/data/models.dart';

void main() {
  final item_json = {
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
    'serial': 'AB123',
    'notes': 'Clean',
    'is_rare': true,
    'line_length': 2,
    'has_front_photo': true,
    'has_back_photo': false,
    'status': 'active',
    'cell_index': 3,
  };

  test('item parses every contract field', () {
    final item = Item.from_json(item_json);
    expect(item.id, 12);
    expect(item.owner_name, 'Maria Santos');
    expect(item.slot_index, 1);
    expect(item.cell_index, 3);
    expect(item.is_rare, isTrue);
    expect(item.is_active, isTrue);
    expect(item.has_photo(PhotoSide.front), isTrue);
    expect(item.has_photo(PhotoSide.back), isFalse);
    expect(item.headline, 'PHP 500 - 1987');
    expect(item.price_text, 'PHP 4,500');
  });

  test('swap and collected items show their own price text', () {
    final swap = Item.from_json({...item_json, 'offer': 'swap', 'price': 0});
    expect(swap.price_text, 'For Swap');
    final collected = Item.from_json({
      ...item_json,
      'status': 'collected',
      'price': 0,
    });
    expect(collected.price_text, 'In Collection');
    expect(collected.status_text, 'Collected');
  });

  test('an unknown status reads as collected and bad fields do not throw', () {
    final item = Item.from_json({'id': '7', 'status': 'weird', 'price': 'x'});
    expect(item.id, 7);
    expect(item.status, 'collected');
    expect(item.price, 0);
    expect(item.owner_name, '');
    expect(Item.from_json(null).id, 0);
  });

  test('collector parses counts and progress', () {
    final collector = Collector.from_json({
      'id': 3,
      'full_name': 'Maria Santos',
      'is_me': false,
      'filled_cells': 21,
      'total_cells': 84,
      'collected': 14,
      'listed': 7,
      'sold': 5,
      'rare': 3,
      'member_since': 1764000000000,
    });
    expect(collector.filled_cells, 21);
    expect(collector.progress, 0.25);
    expect(collector.is_me, isFalse);
  });

  test('progress is zero when there are no cells', () {
    final collector = Collector.from_json({'id': 1, 'total_cells': 0});
    expect(collector.progress, 0);
  });

  test('slot view returns cells in cell order with empty cells kept', () {
    final view = SlotView.from_json({
      'slot': {
        'slot_index': 1,
        'denomination': 'PHP 500',
        'cell_count': 3,
        'filled': 1,
        'listed': 1,
      },
      'cells': [
        {'cell_index': 2, 'label': 'New Design', 'item': item_json},
        {'cell_index': 0, 'label': 'English', 'item': null},
        {'cell_index': 1, 'label': 'Pilipino', 'item': null},
      ],
    });
    expect(view.slot.title, 'PHP 500');
    expect(view.cells.map((cell) => cell.cell_index), [0, 1, 2]);
    expect(view.cells[0].item, isNull);
    expect(view.cells[2].item?.id, 12);
    expect(view.slot.progress, closeTo(1 / 3, 0.0001));
  });

  test('collectors page and collection parse lists', () {
    final page = CollectorsPage.from_json({
      'collectors': [
        {'id': 1, 'full_name': 'A'},
        {'id': 2, 'full_name': 'B'},
      ],
      'total': 38,
    });
    expect(page.collectors.length, 2);
    expect(page.total, 38);
    final collection = Collection.from_json({
      'collector': {'id': 1, 'full_name': 'A'},
      'slots': [
        {'slot_index': 0, 'denomination': '20 peso coin', 'cell_count': 6},
      ],
    });
    expect(collection.slots.single.title, '20 Peso Coin');
  });
}
