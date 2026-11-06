import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';

import '../../helpers/fake_http_adapter.dart';

const _cafeJson = {
  'id': 12,
  'name': 'Bean Spot',
  'category': {'id': 1, 'name': 'Kafe', 'slug': 'kafe'},
  'address': null,
  'latitude': -6.5953,
  'longitude': 106.7948,
  'rating_avg': 0.0,
  'rating_count': 0,
  'distance_m': 75,
};

CafeRepository repositoryFor(FakeHttpAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'))..httpClientAdapter = adapter;

  return CafeRepository(dio);
}

void main() {
  test('categories are parsed', () async {
    final adapter = FakeHttpAdapter({
      'data': [
        {'id': 1, 'name': 'Kafe', 'slug': 'kafe'},
        {'id': 2, 'name': 'Warkop', 'slug': 'warkop'},
      ],
    });

    final categories = await repositoryFor(adapter).categories();

    expect(adapter.lastRequest!.path, '/categories');
    expect(categories.map((c) => c.name), ['Kafe', 'Warkop']);
  });

  test('the list sends only the values it was given and parses the page', () async {
    final adapter = FakeHttpAdapter({
      'data': [_cafeJson],
      'meta': {'current_page': 1, 'last_page': 3, 'per_page': 20, 'total': 41},
    });

    final page = await repositoryFor(adapter).list(query: '  kopi  ', categoryId: 1);

    final params = adapter.lastRequest!.queryParameters;
    expect(adapter.lastRequest!.path, '/cafes');
    expect(params['q'], 'kopi');
    expect(params['category_id'], 1);
    expect(params['page'], 1);
    expect(params.containsKey('lat'), isFalse);
    expect(params.containsKey('sort'), isFalse);

    expect(page.items.single.name, 'Bean Spot');
    expect(page.items.single.distanceM, 75);
    expect(page.items.single.hasRatings, isFalse);
    expect(page.total, 41);
    expect(page.hasMore, isTrue);
  });

  test('a blank search is not sent', () async {
    final adapter = FakeHttpAdapter({
      'data': <Object>[],
      'meta': {'current_page': 1, 'last_page': 1, 'per_page': 20, 'total': 0},
    });

    await repositoryFor(adapter).list(query: '   ');

    expect(adapter.lastRequest!.queryParameters.containsKey('q'), isFalse);
  });

  test('the list sends the location, distance limit and sort', () async {
    final adapter = FakeHttpAdapter({
      'data': <Object>[],
      'meta': {'current_page': 2, 'last_page': 2, 'per_page': 10, 'total': 11},
    });

    final page = await repositoryFor(adapter).list(
      latitude: -6.595,
      longitude: 106.7942,
      maxDistanceM: 3000,
      sort: CafeSort.rating,
      minRating: 4,
      page: 2,
      perPage: 10,
    );

    final params = adapter.lastRequest!.queryParameters;
    expect(params['lat'], -6.595);
    expect(params['lng'], 106.7942);
    expect(params['max_distance_m'], 3000);
    expect(params['sort'], 'rating');
    expect(params['min_rating'], 4);
    expect(params['page'], 2);
    expect(params['per_page'], 10);
    expect(page.hasMore, isFalse);
  });

  test('nearby sends the point and radius and parses the cafes', () async {
    final adapter = FakeHttpAdapter({
      'data': [_cafeJson],
    });

    final cafes = await repositoryFor(adapter).nearby(
      latitude: -6.595,
      longitude: 106.7942,
      radiusM: 1500,
    );

    final params = adapter.lastRequest!.queryParameters;
    expect(adapter.lastRequest!.path, '/cafes/nearby');
    expect(params['lat'], -6.595);
    expect(params['radius_m'], 1500);
    expect(cafes.single.distanceM, 75);
  });

  test('map markers are parsed and the bounding box is sent', () async {
    final adapter = FakeHttpAdapter({
      'data': [
        {'id': 12, 'name': 'Bean Spot', 'latitude': -6.5953, 'longitude': 106.7948, 'category_id': 1},
      ],
    });

    final bbox = CafeRepository.boundingBox(106.78, -6.61, 106.81, -6.58);
    final markers = await repositoryFor(adapter).markers(bbox: bbox);

    expect(adapter.lastRequest!.path, '/cafes/map');
    expect(adapter.lastRequest!.queryParameters['bbox'], '106.78,-6.61,106.81,-6.58');
    expect(markers.single.categoryId, 1);
    expect(markers.single.longitude, 106.7948);
  });

  test('the detail is parsed, including optional fields that are empty', () async {
    final adapter = FakeHttpAdapter({
      'data': {
        ..._cafeJson,
        'description': null,
        'phone': '+6281234567890',
        'website': null,
        'opening_hours': 'Mo-Su 08:00-22:00',
      },
    });

    final detail = await repositoryFor(adapter).detail(12, latitude: -6.595, longitude: 106.7942);

    expect(adapter.lastRequest!.path, '/cafes/12');
    expect(adapter.lastRequest!.queryParameters['lat'], -6.595);
    expect(detail.phone, '+6281234567890');
    expect(detail.openingHours, 'Mo-Su 08:00-22:00');
    expect(detail.description, isNull);
    expect(detail.website, isNull);
    expect(detail.category.slug, 'kafe');
  });

  test('an API error becomes an ApiError with its code', () async {
    final adapter = FakeHttpAdapter(
      {'message': 'Resource not found.', 'code': 'NOT_FOUND'},
      status: 404,
    );

    await expectLater(
      repositoryFor(adapter).detail(999),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'NOT_FOUND')),
    );
  });

  test('map markers send the same search and filters as the list', () async {
    final adapter = FakeHttpAdapter({'data': <Object>[]});

    await repositoryFor(adapter).markers(
      query: ' bean ',
      categoryId: 2,
      latitude: -6.595,
      longitude: 106.7942,
      maxDistanceM: 3000,
    );

    final params = adapter.lastRequest!.queryParameters;
    expect(params['q'], 'bean');
    expect(params['category_id'], 2);
    expect(params['lat'], -6.595);
    expect(params['lng'], 106.7942);
    expect(params['max_distance_m'], 3000);
    expect(params.containsKey('bbox'), isFalse);
  });
}
