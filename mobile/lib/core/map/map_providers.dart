import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How map tiles are downloaded. Tests replace this with a blank one.
final tileProviderProvider = Provider<TileProvider>((ref) {
  return NetworkTileProvider();
});
