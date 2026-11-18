import 'package:latlong2/latlong.dart';

enum RouteMode { walking, driving }

class RouteData {
  const RouteData({
    required this.mode,
    required this.distanceM,
    required this.durationS,
    required this.points,
    required this.attribution,
  });

  factory RouteData.fromJson(Map<String, dynamic> json) {
    return RouteData(
      mode: RouteMode.values.byName(json['mode'] as String),
      distanceM: json['distance_m'] as int,
      durationS: json['duration_s'] as int,
      points: [
        for (final point in json['points'] as List<dynamic>)
          LatLng(
            ((point as List<dynamic>)[0] as num).toDouble(),
            (point[1] as num).toDouble(),
          ),
      ],
      attribution: json['attribution'] as String,
    );
  }

  final RouteMode mode;
  final int distanceM;
  final int durationS;

  /// From the start to the destination.
  final List<LatLng> points;

  /// The credit the routing provider asks us to show.
  final String attribution;
}
