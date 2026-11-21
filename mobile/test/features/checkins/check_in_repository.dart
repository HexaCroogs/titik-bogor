import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/checkins/data/check_in_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';

import '../../helpers/fake_http_adapter.dart';

CheckInRepository repositoryFor(FakeHttpAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'))..httpClientAdapter = adapter;

  return CheckInRepository(dio);
}

final _fix = UserLocation(
  latitude: -6.5950,
  longitude: 106.7942,
  accuracyMeters: 12,
  capturedAt: DateTime.utc(2026, 11, 10, 3),
  isMocked: true,
);

void main() {
  test('a check-in sends the position, accuracy, time and mock flag', () async {
    final adapter = FakeHttpAdapter({
      'data': {
        'id': 5,
        'cafe': {'id': 12, 'name': 'Bean Spot'},
        'checked_in_at': '2026-11-10T03:00:00+00:00',
        'check_in_date': '2026-11-10',
        'distance_m': 75,
        'points_awarded': 10,
        'total_points': 40,
      },
    });

    final result = await repositoryFor(adapter).checkIn(12, _fix);

    final request = adapter.lastRequest!;
    expect(request.method, 'POST');
    expect(request.path, '/cafes/12/check-ins');

    final body = request.data as Map<String, dynamic>;
    expect(body['lat'], -6.5950);
    expect(body['lng'], 106.7942);
    expect(body['accuracy'], 12);
    expect(body['captured_at'], '2026-11-10T03:00:00.000Z');
    expect(body['is_mock'], isTrue);

    expect(result.cafeName, 'Bean Spot');
    expect(result.pointsAwarded, 10);
    expect(result.totalPoints, 40);
    expect(result.distanceM, 75);
  });

  test('a refusal keeps its code and details', () async {
    final adapter = FakeHttpAdapter(
      {
        'message': 'You are too far from this place to check in.',
        'code': 'CHECKIN_OUT_OF_RANGE',
        'details': {'distance_m': 312, 'radius_m': 100},
      },
      status: 422,
    );

    await expectLater(
      repositoryFor(adapter).checkIn(12, _fix),
      throwsA(
        isA<ApiError>()
            .having((e) => e.code, 'code', 'CHECKIN_OUT_OF_RANGE')
            .having((e) => e.details['distance_m'], 'distance', 312),
      ),
    );
  });

  test('the history is requested page by page and parsed', () async {
    final adapter = FakeHttpAdapter({
      'data': [
        {
          'id': 5,
          'cafe': {'id': 12, 'name': 'Bean Spot'},
          'checked_in_at': '2026-11-10T03:00:00+00:00',
          'check_in_date': '2026-11-10',
          'distance_m': 75,
          'points_awarded': 10,
        },
      ],
      'meta': {'current_page': 2, 'last_page': 3, 'per_page': 20, 'total': 41},
    });

    final page = await repositoryFor(adapter).history(page: 2);

    expect(adapter.lastRequest!.path, '/me/check-ins');
    expect(adapter.lastRequest!.queryParameters['page'], 2);
    expect(page.items.single.cafeName, 'Bean Spot');
    expect(page.items.single.checkInDate, '2026-11-10');
    expect(page.hasMore, isTrue);
    expect(page.total, 41);
  });
}
