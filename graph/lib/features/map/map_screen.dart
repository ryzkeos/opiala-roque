import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/data/models.dart';
import '../../core/geo/geo.dart';
import '../../core/routing/overpass_client.dart';
import '../../core/routing/route_planner.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/justify_row.dart';
import '../../core/widgets/label_text.dart';
import '../../core/widgets/map_markers.dart';
import '../../core/widgets/map_pill.dart';
import '../../core/widgets/marquee_text.dart';
import '../../core/widgets/seller_sheet.dart';
import 'map_defaults.dart';
import 'osm_layers.dart';
import 'route_card.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _map = MapController();
  final RoutePlanner _planner = RoutePlanner();
  bool _ready = false;
  bool _planning = false;
  List<RouteResult> _options = const [];
  int _pick = 0;

  RouteResult? get _route => _options.isEmpty ? null : _options[_pick];
  String? _error;
  bool _await_fix = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _locate();
      final state = AppScope.read(context);
      state.refresh_sellers();
      state.load_my_place();
    });
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _move(LatLng point, double zoom) {
    if (!_ready) return;
    _map.move(point, zoom);
  }

  Future<void> _locate() async {
    final state = AppScope.read(context);
    await state.locate();
    if (!mounted) return;
    final point = state.start_point;
    if (point != null) _move(point, MapDefaults.focus_zoom);
  }

  void _fit(List<LatLng> points) {
    if (!_ready || points.length < 2) return;
    _map.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.all(56),
      ),
    );
  }

  Future<void> _plan(List<SellerPlace> sellers) async {
    final state = AppScope.read(context);
    final from = state.start_point;
    if (from == null || sellers.isEmpty) return;
    setState(() {
      _planning = true;
      _error = null;
      _options = const [];
      _pick = 0;
    });
    try {
      final result = await _planner.plan_options(from, [
        for (final seller in sellers)
          RouteTarget(
            owner_id: seller.owner_id,
            lat: seller.lat,
            lng: seller.lng,
          ),
      ]);
      if (!mounted) return;
      setState(() => _options = result);
      _fit(result.first.points);
    } on RouteException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'The path could not be found.');
    } finally {
      if (mounted) setState(() => _planning = false);
    }
  }

  Future<void> _open_seller(SellerPlace seller) async {
    final state = AppScope.read(context);
    final from = state.start_point;
    final straight = from == null
        ? null
        : distance_m(from.latitude, from.longitude, seller.lat, seller.lng);
    final route_it = await show_seller_sheet(
      context,
      seller: seller,
      straight_m: straight,
      can_route: from != null,
    );
    if (route_it && mounted) await _plan([seller]);
  }

  Future<void> _fix_location() async {
    _await_fix = true;
    await AppScope.read(context).fix_location();
  }

  void _clear() => setState(() {
    _options = const [];
    _pick = 0;
    _error = null;
  });

  SellerPlace? _route_seller(List<SellerPlace> sellers) {
    final route = _route;
    if (route == null) return null;
    for (final seller in sellers) {
      if (seller.owner_id == route.owner_id) return seller;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (state.route_request != null && state.tab_index == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final id = state.take_route_request();
        if (id == null || !mounted) return;
        for (final seller in state.sellers) {
          if (seller.owner_id == id) {
            _plan([seller]);
            return;
          }
        }
      });
    }
    final scheme = Theme.of(context).colorScheme;
    final sellers = state.sellers;
    final start = state.start_point;
    final route = _route;
    final route_seller = _route_seller(sellers);
    final first_center =
        start ??
        (sellers.isNotEmpty
            ? LatLng(sellers.first.lat, sellers.first.lng)
            : MapDefaults.center);
    final start_text = start == null
        ? 'No Start Point'
        : (state.start_is_manual ? 'Manual Start' : 'My Location');
    final issue = state.location_issue;
    final problem = _error ?? state.sellers_error;
    final has_problem = issue != null || problem != null;
    if (_await_fix && start != null && !state.start_is_manual) {
      _await_fix = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _move(start, MapDefaults.focus_zoom);
      });
    }
    final status_icon = issue != null
        ? Icons.location_off_outlined
        : problem != null
        ? Icons.error_outline_rounded
        : sellers.isEmpty
        ? Icons.storefront_outlined
        : start == null
        ? Icons.person_pin_circle_outlined
        : Icons.touch_app_outlined;
    final status_title = issue != null
        ? issue.title
        : _error != null
        ? 'Path Not Found'
        : state.sellers_error != null
        ? 'Sellers Not Loaded'
        : sellers.isEmpty
        ? 'No Sellers Yet'
        : start == null
        ? 'Set A Start Point'
        : 'Tap A Seller';
    final status_body =
        issue?.sentence ??
        problem ??
        (sellers.isEmpty
            ? 'Sellers appear after they set a meeting point.'
            : start == null
            ? 'Allow location, or long press the map.'
            : 'Tap a seller, or find the nearest one.');
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCenter: first_center,
                  initialZoom: start == null
                      ? MapDefaults.zoom
                      : MapDefaults.focus_zoom,
                  minZoom: 3,
                  maxZoom: 19,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onMapReady: () => _ready = true,
                  onLongPress: (_, point) {
                    state.set_manual_start(point);
                    setState(() {
                      _options = const [];
                      _pick = 0;
                    });
                  },
                ),
                children: [
                  const OsmTileLayer(),
                  if (route != null)
                    PolylineLayer(
                      polylines: [
                        for (var i = 0; i < _options.length; i++)
                          if (i != _pick)
                            Polyline(
                              points: _options[i].points,
                              strokeWidth: 4,
                              color: AppColors.accent.withAlpha(110),
                            ),
                        Polyline(
                          points: route.points,
                          strokeWidth: 6,
                          color: AppColors.accent,
                          borderStrokeWidth: 2,
                          borderColor: AppColors.primary_dark,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      for (final seller in sellers)
                        Marker(
                          point: LatLng(seller.lat, seller.lng),
                          width: 56,
                          height: 56,
                          child: GestureDetector(
                            onTap: () => _open_seller(seller),
                            child: SellerMarker(
                              count: seller.item_count,
                              selected:
                                  route_seller?.owner_id == seller.owner_id,
                            ),
                          ),
                        ),
                      if (state.my_place != null)
                        Marker(
                          point: LatLng(
                            state.my_place!.lat,
                            state.my_place!.lng,
                          ),
                          width: 44,
                          height: 44,
                          alignment: Alignment.topCenter,
                          child: const PinMarker(),
                        ),
                      if (start != null)
                        Marker(
                          point: start,
                          width: 28,
                          height: 28,
                          child: const StartMarker(),
                        ),
                    ],
                  ),
                  const OsmAttribution(),
                ],
              ),
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: SafeArea(
                  bottom: false,
                  child: JustifyRow(
                    gap: 8,
                    children: [
                      MapPill(
                        label: '${sellers.length} Sellers',
                        icon: Icons.storefront_rounded,
                      ),
                      MapPill(label: start_text, icon: Icons.person_pin_circle_rounded),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Material(
          color: scheme.surface,
          child: Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: scheme.outline)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (route != null && route_seller != null) ...[
                      RouteCard(
                        seller_name: route_seller.owner_name,
                        place_text: route_seller.place_text,
                        item_count: route_seller.item_count,
                        route: route,
                        options: _options,
                        picked: _pick,
                        on_pick: (index) => setState(() => _pick = index),
                        on_clear: _clear,
                      ),
                      const SizedBox(height: 12),
                    ] else ...[
                      InkWell(
                        onTap: issue == null ? null : _fix_location,
                        borderRadius: BorderRadius.circular(12),
                        child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: !has_problem
                                  ? scheme.primaryContainer
                                  : scheme.errorContainer,
                            ),
                            child: Icon(
                              status_icon,
                              size: 20,
                              color: !has_problem
                                  ? scheme.primary
                                  : scheme.onErrorContainer,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MarqueeText(
                                  status_title,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                LabelText(
                                  status_body,
                                  max_lines: 2,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: !has_problem
                                        ? scheme.onSurfaceVariant
                                        : scheme.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (issue != null)
                            Icon(
                              Icons.chevron_right_rounded,
                              color: scheme.onSurfaceVariant,
                            ),
                        ],
                      ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    FitRow(
                  actions: [
                    FitAction(
                      label: 'Nearest',
                      icon: Icons.near_me_rounded,
                      busy: _planning,
                      on_pressed:
                          (_planning || start == null || sellers.isEmpty)
                          ? null
                          : () => _plan(sellers),
                    ),
                    FitAction(
                      label: 'Locate',
                      icon: Icons.my_location_rounded,
                      outlined: true,
                      busy: state.locating,
                      on_pressed: state.locating ? null : _locate,
                    ),
                    FitAction(
                      label: 'Refresh',
                      icon: Icons.refresh_rounded,
                      outlined: true,
                      busy: state.sellers_loading,
                      on_pressed: state.sellers_loading
                          ? null
                          : state.refresh_sellers,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  ],
    );
  }
}
