import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/directions/data/route_models.dart';
import 'package:titik_bogor/features/directions/data/route_repository.dart';

import '../../helpers/fake_http_adapter.dart';

RouteRepository repositoryFor(FakeHttpAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'))..httpClientAdapter = adapter;

  return RouteRepository(dio);
}

void main() {
  test('the route is requested with the start, the cafe and the mode', () async {
    final adapter = FakeHttpAdapter({
      'data': {
        'mode': 'driving',
        'distance_m': 843,
        'duration_s': 604,
        'bbox': [106.7942, -6.5953, 106.7948, -6.5948],
        'points': [
          [-6.5950, 106.7942],
          [-6.5953, 106.7948],
        ],
        'attribution': 'openrouteservice.org | OpenStreetMap contributors',
      },
    });

    final route = await repositoryFor(adapter).route(
      cafeId: 12,
      latitude: -6.5950,
      longitude: 106.7942,
      mode: RouteMode.driving,
    );

    final request = adapter.lastRequest!;
    expect(request.path, '/cafes/12/route');
    expect(request.queryParameters['lat'], -6.5950);
    expect(request.queryParameters['lng'], 106.7942);
    expect(request.queryParameters['mode'], 'driving');

    expect(route.mode, RouteMode.driving);
    expect(route.distanceM, 843);
    expect(route.durationS, 604);
    expect(route.points.length, 2);
    expect(route.points.first.latitude, -6.5950);
    expect(route.points.last.longitude, 106.7948);
  });

  test('a routing error keeps its code', () async {
    final adapter = FakeHttpAdapter(
      {
        'message': 'This place is too far to walk. Try the driving route.',
        'code': 'ROUTE_TOO_FAR',
      },
      status: 422,
    );

    await expectLater(
      repositoryFor(adapter).route(
        cafeId: 1,
        latitude: -6.595,
        longitude: 106.794,
        mode: RouteMode.walking,
      ),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'ROUTE_TOO_FAR')),
    );
  });
}
