import 'array_client.dart';
import 'models.dart';

class _Entry<T> {
  _Entry(this.value) : stored_at = DateTime.now();

  final T value;
  final DateTime stored_at;
}

class StackRepository {
  StackRepository(this.client, {this.max_age = const Duration(seconds: 60)});

  static const int page_size = 10;

  final ArrayClient client;
  final Duration max_age;

  final Map<String, _Entry<CollectorsPage>> _pages = {};
  final Map<int, _Entry<Collection>> _collections = {};
  final Map<String, _Entry<SlotView>> _slots = {};
  final Map<int, Item> _items = {};
  final Map<String, Future<String?>> _photos = {};

  bool _fresh(_Entry<Object?>? entry) =>
      entry != null && DateTime.now().difference(entry.stored_at) < max_age;

  void clear() {
    _pages.clear();
    _collections.clear();
    _slots.clear();
    _items.clear();
    _photos.clear();
  }

  Future<CollectorsPage> collectors(int page, String query, bool refresh) async {
    final key = '${query.trim().toLowerCase()}|$page';
    final cached = _pages[key];
    if (!refresh && cached != null && _fresh(cached)) return cached.value;
    final result = await client.list_collectors(
      query: query,
      limit: page_size,
      offset: (page - 1) * page_size,
    );
    _pages[key] = _Entry(result);
    return result;
  }

  Future<Collection> collection(int user_id, bool refresh) async {
    final cached = _collections[user_id];
    if (!refresh && cached != null && _fresh(cached)) return cached.value;
    final result = await client.get_collection(user_id);
    _collections[user_id] = _Entry(result);
    return result;
  }

  Future<SlotView> slot(int user_id, int slot_index, bool refresh) async {
    final key = '$user_id|$slot_index';
    final cached = _slots[key];
    if (!refresh && cached != null && _fresh(cached)) return cached.value;
    final result = await client.get_slot(user_id, slot_index);
    _slots[key] = _Entry(result);
    for (final cell in result.cells) {
      final item = cell.item;
      if (item != null) _items[item.id] = item;
    }
    return result;
  }

  Future<Item> item(int item_id, bool refresh) async {
    final cached = _items[item_id];
    if (!refresh && cached != null) return cached;
    final result = await client.get_item(item_id);
    _items[item_id] = result;
    return result;
  }

  Future<String?> photo(int item_id, PhotoSide side) {
    final key = '${item_id}_${side.name}';
    return _photos.putIfAbsent(key, () async {
      final path = await client.photo_path(item_id, side);
      if (path == null) _photos.remove(key);
      return path;
    });
  }
}
