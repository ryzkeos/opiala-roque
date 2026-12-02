import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

enum LocationIssue {
  off('Location Is Off', 'Turn It On'),
  denied('Location Not Allowed', 'Allow It'),
  blocked('Location Not Allowed', 'Open Settings'),
  unreadable('Location Not Found', 'Try Again');

  const LocationIssue(this.title, this.action);

  final String title;
  final String action;

  String get hint => 'Tap To $action';

  String get sentence =>
      'Tap to ${action.toLowerCase()}, or long press the map.';
}

class LocationResult {
  const LocationResult({this.point, this.issue});

  final LatLng? point;
  final LocationIssue? issue;
}

class LocationService {
  LocationService._();

  static Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult(issue: LocationIssue.off);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(issue: LocationIssue.blocked);
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult(issue: LocationIssue.denied);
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
        return const LocationResult(issue: LocationIssue.unreadable);
      }
    } catch (_) {
      return const LocationResult(issue: LocationIssue.unreadable);
    }
  }

  static Future<void> open_settings(LocationIssue issue) async {
    try {
      if (issue == LocationIssue.off) {
        await Geolocator.openLocationSettings();
      } else if (issue == LocationIssue.blocked) {
        await Geolocator.openAppSettings();
      }
    } catch (_) {
      return;
    }
  }
}
