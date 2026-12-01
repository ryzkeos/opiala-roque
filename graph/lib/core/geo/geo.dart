import 'dart:math' as math;

const double earth_radius_m = 6371008.8;
const double travel_speed_kmh = 25;

double _radians(double degrees) => degrees * math.pi / 180;

double distance_m(double lat_a, double lng_a, double lat_b, double lng_b) {
  final d_lat = _radians(lat_b - lat_a);
  final d_lng = _radians(lng_b - lng_a);
  final half_lat = math.sin(d_lat / 2);
  final half_lng = math.sin(d_lng / 2);
  final a =
      half_lat * half_lat +
      math.cos(_radians(lat_a)) * math.cos(_radians(lat_b)) * half_lng * half_lng;
  return 2 * earth_radius_m * math.asin(math.min(1.0, math.sqrt(a)));
}

String format_distance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  final km = meters / 1000;
  return km < 10 ? '${km.toStringAsFixed(1)} km' : '${km.round()} km';
}

int estimate_minutes(double meters) {
  final per_minute = travel_speed_kmh * 1000 / 60;
  return math.max(1, (meters / per_minute).ceil());
}

String format_minutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours h' : '$hours h $rest min';
}
