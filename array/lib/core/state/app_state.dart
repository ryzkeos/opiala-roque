import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../data/models.dart';

class AppState extends ChangeNotifier {
  AppState() : _shop = MockData.shop_listings();

  bool _signed_in = false;
  UserRole _role = UserRole.buyer;
  final List<Listing> _shop;
  final Set<String> _wishlist = {};

  bool get signed_in => _signed_in;
  UserRole get role => _role;
  bool get is_seller => _role == UserRole.seller;
  List<Listing> get shop => List.unmodifiable(_shop);
  int get active_count =>
      _shop.where((l) => l.status == ListingStatus.active).length;
  int get sold_count =>
      _shop.where((l) => l.status == ListingStatus.sold).length;
  int get buyer_total => _shop.fold(0, (sum, l) => sum + l.buyer_count);
  int get sales_total => _shop
      .where((l) => l.status == ListingStatus.sold)
      .fold(0, (sum, l) => sum + l.price);
  int get wishlist_count => _wishlist.length;

  void sign_in() {
    _signed_in = true;
    notifyListeners();
  }

  void sign_out() {
    _signed_in = false;
    _role = UserRole.buyer;
    notifyListeners();
  }

  void set_role(UserRole value) {
    if (_role == value) return;
    _role = value;
    notifyListeners();
  }

  bool is_saved(String id) => _wishlist.contains(id);

  void toggle_saved(String id) {
    if (!_wishlist.remove(id)) _wishlist.add(id);
    notifyListeners();
  }

  void add_listing(Listing listing) {
    _shop.insert(0, listing);
    notifyListeners();
  }

  void mark_sold(String id) {
    for (final l in _shop) {
      if (l.id == id) l.status = ListingStatus.sold;
    }
    notifyListeners();
  }

  void update_price(String id, int price) {
    for (final l in _shop) {
      if (l.id == id) l.price = price;
    }
    notifyListeners();
  }

  Listing? find_listing(String id) {
    for (final l in _shop) {
      if (l.id == id) return l;
    }
    return null;
  }

  void remove_listing(String id) {
    _shop.removeWhere((l) => l.id == id);
    notifyListeners();
  }

  int count_in_slot(int slot_index) =>
      _shop.where((l) => l.slot_index == slot_index).length;

  List<Listing> shop_in_slot(int slot_index) =>
      _shop.where((l) => l.slot_index == slot_index).toList();
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope!.notifier!;
  }
}
