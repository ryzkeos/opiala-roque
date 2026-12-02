import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models.dart';
import '../data/provider_client.dart';
import '../errors/app_exception.dart';
import '../geo/geo.dart';
import '../location/location_service.dart';
import '../routing/local_roads.dart';
import '../routing/route_planner.dart';
import '../structures/road_graph.dart';

enum Gate { loading, not_installed, outdated, not_ready, signed_out, signed_in }

class AppState extends ChangeNotifier {
  static const String _token_key = 'session_token';
  static const String _theme_key = 'theme_mode';

  final ProviderClient client = ProviderClient();
  SharedPreferences? _prefs;

  Gate gate = Gate.loading;
  String gate_message = '';
  String? token;
  AppUser? user;
  ThemeMode theme_mode = ThemeMode.system;
  int tab_index = 0;
  int revision = 0;

  MyPlace? my_place;
  List<SellerPlace> sellers = const [];
  bool sellers_loading = false;
  String? sellers_error;

  RoadGraph? roads;
  bool roads_loaded = false;
  Map<int, RouteResult> road_ranks = const {};
  int? route_request;

  LatLng? start_point;
  bool start_is_manual = false;
  bool locating = false;
  LocationIssue? location_issue;

  bool get signed_in => gate == Gate.signed_in && user != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    final saved_theme = prefs.getString(_theme_key);
    theme_mode = ThemeMode.values.firstWhere(
      (mode) => mode.name == saved_theme,
      orElse: () => ThemeMode.system,
    );
    token = prefs.getString(_token_key);
    load_roads();
    await check_provider();
  }

  Future<void> check_provider() async {
    gate = Gate.loading;
    notifyListeners();
    try {
      if (!await client.is_installed()) {
        gate = Gate.not_installed;
        gate_message =
            'Install Peso Collector on this phone, then open Peso Graph again.';
        notifyListeners();
        return;
      }
      await client.ping();
    } on AppException catch (error) {
      gate = error.code == 'array_outdated' ? Gate.outdated : Gate.not_ready;
      gate_message = error.message;
      notifyListeners();
      return;
    } catch (_) {
      gate = Gate.not_ready;
      gate_message = 'Open Peso Collector once, then try again.';
      notifyListeners();
      return;
    }
    final saved = token;
    if (saved != null) {
      try {
        user = await client.me(saved);
        gate = Gate.signed_in;
        notifyListeners();
        return;
      } on AppException catch (error) {
        if (error.code != 'unauthorized') {
          gate = Gate.not_ready;
          gate_message = error.message;
          notifyListeners();
          return;
        }
        await _forget_session();
      }
    }
    gate = Gate.signed_out;
    notifyListeners();
  }

  Future<void> _forget_session() async {
    token = null;
    user = null;
    my_place = null;
    sellers = const [];
    sellers_error = null;
    road_ranks = const {};
    route_request = null;
    tab_index = 0;
    await _prefs?.remove(_token_key);
  }

  Future<void> _start_session(AuthResult result) async {
    token = result.token;
    user = result.user;
    tab_index = 0;
    gate = Gate.signed_in;
    await _prefs?.setString(_token_key, result.token);
    notifyListeners();
  }

  Future<void> sign_up({
    required String full_name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final result = await client.sign_up(
      full_name: full_name,
      email: email,
      mobile: mobile,
      password: password,
    );
    await _start_session(result);
  }

  Future<void> sign_in(String email, String password) async {
    final result = await client.sign_in(email, password);
    await _start_session(result);
  }

  Future<void> sign_out() async {
    final saved = token;
    await _forget_session();
    gate = Gate.signed_out;
    notifyListeners();
    if (saved != null) {
      try {
        await client.sign_out(saved);
      } catch (_) {
        return;
      }
    }
  }

  Future<T> authed<T>(Future<T> Function(String token) action) async {
    final saved = token;
    if (saved == null) {
      throw const AppException('Sign in again.', code: 'unauthorized');
    }
    try {
      return await action(saved);
    } on AppException catch (error) {
      if (error.code == 'unauthorized') {
        await _forget_session();
        gate = Gate.signed_out;
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> refresh_user() async {
    final current = token;
    if (current == null) return;
    try {
      final next = await authed(client.me);
      if (token != current) return;
      user = next;
      notifyListeners();
    } on AppException {
      return;
    }
  }

  Future<void> refresh_sellers() async {
    sellers_loading = true;
    sellers_error = null;
    notifyListeners();
    try {
      sellers = await authed((saved) => client.list_places(saved));
    } on AppException catch (error) {
      sellers_error = error.message;
    } catch (_) {
      sellers_error = 'The sellers could not be loaded.';
    }
    sellers_loading = false;
    rank_by_road();
    revision++;
    notifyListeners();
  }

  Future<void> load_my_place() async {
    try {
      my_place = await authed((saved) => client.my_place(saved));
    } catch (_) {
      my_place = null;
    }
    notifyListeners();
  }

  Future<void> save_my_place({
    required double lat,
    required double lng,
    required String label,
  }) async {
    my_place = await authed(
      (saved) => client.set_place(saved, lat: lat, lng: lng, label: label),
    );
    notifyListeners();
  }

  Future<void> clear_my_place() async {
    await authed((saved) => client.clear_place(saved));
    my_place = null;
    notifyListeners();
  }

  Future<void> locate() async {
    locating = true;
    location_issue = null;
    notifyListeners();
    final result = await LocationService.current();
    if (result.point != null) {
      start_point = result.point;
      start_is_manual = false;
      rank_by_road();
    } else {
      location_issue = result.issue;
    }
    locating = false;
    notifyListeners();
  }

  Future<void> fix_location() async {
    final issue = location_issue;
    if (issue == LocationIssue.off || issue == LocationIssue.blocked) {
      await LocationService.open_settings(issue!);
      return;
    }
    await locate();
  }

  void set_manual_start(LatLng point) {
    start_point = point;
    start_is_manual = true;
    location_issue = null;
    rank_by_road();
    notifyListeners();
  }

  Future<void> set_theme_mode(ThemeMode mode) async {
    theme_mode = mode;
    await _prefs?.setString(_theme_key, mode.name);
    notifyListeners();
  }

  Future<void> load_roads() async {
    roads = await LocalRoads.graph();
    roads_loaded = true;
    rank_by_road();
    notifyListeners();
  }

  void rank_by_road() {
    final graph = roads;
    final from = start_point;
    if (graph == null || from == null || sellers.isEmpty) {
      road_ranks = const {};
      return;
    }
    final ranked = RoutePlanner.rank(
      graph,
      from,
      [
        for (final seller in sellers)
          RouteTarget(owner_id: seller.owner_id, lat: seller.lat, lng: seller.lng),
      ],
      max_snap_m: LocalRoads.snap_limit_m,
    );
    road_ranks = {for (final result in ranked) result.owner_id: result};
  }

  double? straight_to(SellerPlace seller) {
    final from = start_point;
    if (from == null) return null;
    return distance_m(from.latitude, from.longitude, seller.lat, seller.lng);
  }

  List<SellerPlace> sellers_by_distance() {
    final list = List<SellerPlace>.of(sellers);
    list.sort((a, b) {
      final road_a = road_ranks[a.owner_id]?.meters;
      final road_b = road_ranks[b.owner_id]?.meters;
      if (road_a != null && road_b != null) return road_a.compareTo(road_b);
      if (road_a != null) return -1;
      if (road_b != null) return 1;
      final straight_a = straight_to(a);
      final straight_b = straight_to(b);
      if (straight_a != null && straight_b != null) {
        return straight_a.compareTo(straight_b);
      }
      return a.owner_name.toLowerCase().compareTo(b.owner_name.toLowerCase());
    });
    return list;
  }

  String get nearest_text {
    final ordered = sellers_by_distance();
    if (ordered.isEmpty) return '-';
    final top = ordered.first;
    final meters = road_ranks[top.owner_id]?.meters ?? straight_to(top);
    return meters == null ? '-' : format_distance(meters);
  }

  void request_route(int owner_id) {
    route_request = owner_id;
    tab_index = 1;
    notifyListeners();
  }

  int? take_route_request() {
    final id = route_request;
    route_request = null;
    return id;
  }

  void go_to_tab(int index) {
    if (tab_index == index) return;
    tab_index = index;
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  }

  static AppState read(BuildContext context) {
    return context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
  }
}
