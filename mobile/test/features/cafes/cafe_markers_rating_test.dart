import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';

/// Answers every request with an empty list of pins, and remembers the requests.
class RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    return ResponseBody.fromString(
      '{"data":[]}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  CafeRepository repositoryWith(RecordingAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter;

    return CafeRepository(dio);
  }

  test('the map pins are asked for with the minimum rating', () async {
    final adapter = RecordingAdapter();

    await repositoryWith(adapter).markers(categoryId: 2, minRating: 4.5);

    final request = adapter.requests.single;
    expect(request.path, '/cafes/map');
    expect(request.queryParameters['min_rating'], 4.5);
    expect(request.queryParameters['category_id'], 2);
  });

  test('without a minimum rating nothing about ratings is sent', () async {
    final adapter = RecordingAdapter();

    await repositoryWith(adapter).markers(categoryId: 2);

    expect(adapter.requests.single.queryParameters.containsKey('min_rating'), isFalse);
  });
}
