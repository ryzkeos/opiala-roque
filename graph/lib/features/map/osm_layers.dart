import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import 'map_defaults.dart';

class OsmTileLayer extends StatelessWidget {
  const OsmTileLayer({super.key});

  @override
  Widget build(BuildContext context) {
    return TileLayer(
      urlTemplate: MapDefaults.tile_url,
      userAgentPackageName: MapDefaults.user_agent,
      maxNativeZoom: 19,
    );
  }
}
