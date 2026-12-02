import 'package:latlong2/latlong.dart';

class MapDefaults {
  MapDefaults._();

  static const LatLng center = LatLng(14.5995, 120.9842);
  static const double zoom = 12;
  static const double focus_zoom = 15;
  static const String tile_url = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String user_agent = 'com.ryzkeos.peso_graph';
}
