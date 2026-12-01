import 'package:flutter_test/flutter_test.dart';
import 'package:peso_graph/core/geo/geo.dart';

void main() {
  test('haversine distance matches a known span', () {
    final meters = distance_m(14.5995, 120.9842, 14.5995, 121.0842);
    expect(meters, closeTo(10760, 40));
    expect(distance_m(14.6, 120.98, 14.6, 120.98), 0);
  });

  test('distance text uses meters and kilometers', () {
    expect(format_distance(850), '850 m');
    expect(format_distance(1500), '1.5 km');
    expect(format_distance(12400), '12 km');
  });

  test('estimate rounds up and never drops below one minute', () {
    expect(estimate_minutes(1000), 3);
    expect(estimate_minutes(100), 1);
    expect(estimate_minutes(25000), 60);
  });

  test('minutes read as minutes or hours', () {
    expect(format_minutes(45), '45 min');
    expect(format_minutes(60), '1 h');
    expect(format_minutes(75), '1 h 15 min');
  });
}
