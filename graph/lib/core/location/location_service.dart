import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class LocationResult {
  const LocationResult({this.point, this.problem});

  final LatLng? point;
  final String? problem;
}

class LocationService {
  LocationService._();

  static Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult(
          problem: 'Location is off. Turn it on, or long press the map to set a start point.',
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const LocationResult(
          problem: 'Location is not allowed. Allow it in settings, or long press the map to set a start point.',
        );
      }
      try {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 15),
          ),
        );
        return LocationResult(
          point: LatLng(position.latitude, position.longitude),
        );
      } catch (_) {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          return LocationResult(point: LatLng(last.latitude, last.longitude));
        }
        return const LocationResult(
          problem: 'The phone location could not be read. Try again, or long press the map to set a start point.',
        );
      }
    } catch (_) {
      return const LocationResult(
        problem: 'The phone location could not be read.',
      );
    }
  }
}
