import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../config.dart';

/// Tuiles OpenStreetMap. Pour la production, passer à un fournisseur de
/// tuiles (MapTiler, Stadia…) : la politique d'usage d'OSM limite le trafic.
TileLayer fondCarte() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: AppConfig.userAgent,
    );

const attributionOsm = SimpleAttributionWidget(
  source: Text('© OpenStreetMap'),
);
