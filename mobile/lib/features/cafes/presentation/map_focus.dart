import 'package:latlong2/latlong.dart';

/// How the map camera behaves when a pin is tapped.
abstract final class MapFocus {
  /// The zoom level that shows a cafe and its street.
  static const double zoom = 17;

  /// The zoom to end at: [zoom], or the current zoom when that is already closer.
  /// Tapping a pin never zooms the map out.
  static double zoomFor(double current) => current < zoom ? zoom : current;

  /// The point [t] of the way (0 to 1) from [from] to [to].
  static LatLng between(LatLng from, LatLng to, double t) {
    return LatLng(
      from.latitude + (to.latitude - from.latitude) * t,
      from.longitude + (to.longitude - from.longitude) * t,
    );
  }
}
