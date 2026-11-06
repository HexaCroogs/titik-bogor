import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';

/// A 1x1 transparent picture.
final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// Answers every tile request with a blank picture, so tests never use the network.
class BlankTileProvider extends TileProvider {
  BlankTileProvider();

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) => MemoryImage(_pixel);
}
