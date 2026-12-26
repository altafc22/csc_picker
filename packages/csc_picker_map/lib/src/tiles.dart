import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';

/// Where the picture of the map comes from.
@immutable
class CscMapTiles {
  /// Uses any server of map tiles.
  const CscMapTiles({
    required this.urlTemplate,
    required this.attribution,
    this.userAgentPackageName = 'csc_picker_map',
    this.maxZoom = 19,
    this.tileProvider,
  });

  /// Uses the server of OpenStreetMap, which is free but meant for light use.
  ///
  /// Read https://operations.osmfoundation.org/policies/tiles/ before you
  /// publish an app with it. [userAgentPackageName] identifies your app, for
  /// example `com.example.shop`.
  const CscMapTiles.openStreetMap({required String userAgentPackageName})
    : this(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        attribution: '© OpenStreetMap contributors',
        userAgentPackageName: userAgentPackageName,
      );

  /// Uses a map of MapTiler, which needs an API key.
  const CscMapTiles.mapTiler({
    required String apiKey,
    String map = 'streets-v2',
    String userAgentPackageName = 'csc_picker_map',
  }) : this(
         urlTemplate:
             'https://api.maptiler.com/maps/$map/256/{z}/{x}/{y}.png'
             '?key=$apiKey',
         attribution: '© MapTiler © OpenStreetMap contributors',
         userAgentPackageName: userAgentPackageName,
       );

  /// Address of a tile, with `{z}`, `{x}` and `{y}` in it.
  final String urlTemplate;

  /// Credit to show on the map. Map providers require one.
  final String attribution;

  /// Identifies your app to the server.
  final String userAgentPackageName;

  /// The most detailed level the server has.
  final int maxZoom;

  /// Loads the tiles in another way, for example from a cache.
  final TileProvider? tileProvider;
}
