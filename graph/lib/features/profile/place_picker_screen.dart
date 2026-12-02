import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/errors/app_exception.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/fit_row.dart';
import '../../core/widgets/map_markers.dart';
import '../map/map_defaults.dart';
import '../map/osm_layers.dart';

class PlacePickerScreen extends StatefulWidget {
  const PlacePickerScreen({super.key});

  @override
  State<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends State<PlacePickerScreen> {
  final MapController _map = MapController();
  final TextEditingController _label = TextEditingController();
  LatLng? _pin;
  bool _ready = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final place = AppScope.read(context).my_place;
    if (place != null) {
      _pin = LatLng(place.lat, place.lng);
      _label.text = place.label;
    }
  }

  @override
  void dispose() {
    _label.dispose();
    _map.dispose();
    super.dispose();
  }

  Future<void> _use_phone_location() async {
    final state = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    await state.locate();
    if (!mounted) return;
    final point = state.start_point;
    setState(() {
      _busy = false;
      if (point != null && !state.start_is_manual) {
        _pin = point;
      } else {
        _error = state.location_issue?.title ??
            'The phone location is not available.';
      }
    });
    if (_pin != null && _ready) _map.move(_pin!, MapDefaults.focus_zoom);
  }

  Future<void> _save() async {
    final pin = _pin;
    if (pin == null) {
      setState(() => _error = 'Tap the map to place your meeting point.');
      return;
    }
    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await state.save_my_place(
        lat: pin.latitude,
        lng: pin.longitude,
        label: _label.text.trim(),
      );
      navigator.pop();
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'The meeting point could not be saved.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clear() async {
    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await state.clear_my_place();
      navigator.pop();
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'The meeting point could not be cleared.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final center = _pin ?? state.start_point ?? MapDefaults.center;
    return Scaffold(
      appBar: AppBar(title: const Text('Meeting Point')),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: center,
                initialZoom: _pin == null && state.start_point == null
                    ? MapDefaults.zoom
                    : MapDefaults.focus_zoom,
                minZoom: 3,
                maxZoom: 19,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onMapReady: () => _ready = true,
                onTap: (_, point) => setState(() => _pin = point),
              ),
              children: [
                const OsmTileLayer(),
                MarkerLayer(
                  markers: [
                    if (_pin != null)
                      Marker(
                        point: _pin!,
                        width: 44,
                        height: 44,
                        alignment: Alignment.topCenter,
                        child: const PinMarker(),
                      ),
                  ],
                ),
                const OsmAttribution(),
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
                      TextField(
                        controller: _label,
                        maxLength: 60,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Place Label',
                          hintText: 'Mall Entrance',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _error ?? 'Tap the map to place the pin.',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _error == null
                              ? scheme.onSurfaceVariant
                              : scheme.error,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      FitRow(
                        actions: [
                          FitAction(
                            label: 'Save',
                            icon: Icons.check_rounded,
                            busy: _busy,
                            on_pressed: _busy ? null : _save,
                          ),
                          FitAction(
                            label: 'Locate',
                            icon: Icons.my_location_rounded,
                            outlined: true,
                            on_pressed: _busy ? null : _use_phone_location,
                          ),
                          FitAction(
                            label: 'Clear',
                            icon: Icons.delete_outline_rounded,
                            outlined: true,
                            on_pressed: (_busy || state.my_place == null)
                                ? null
                                : _clear,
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
      ),
    );
  }
}
