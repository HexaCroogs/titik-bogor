import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/reviews/data/review_repository.dart';

/// Answers every request with [status] and [body], and remembers the requests.
class RecordingAdapter implements HttpClientAdapter {
  RecordingAdapter({this.status = 200, this.body = const {}});

  final int status;
  final Map<String, dynamic> body;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    return ResponseBody.fromString(
      status == 204 ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> savedBody({int rating = 5, String? comment}) {
  return {
    'data': {
      'id': 7,
      'cafe_id': 12,
      'rating': rating,
      'comment': comment,
      'user': {'username': 'ayu'},
      'is_mine': true,
      'created_at': '2026-11-10T03:00:00+00:00',
      'updated_at': '2026-11-10T03:00:00+00:00',
      'cafe': {'id': 12, 'rating_avg': 5, 'rating_count': 1},
      'new_badges': <dynamic>[],
    },
  };
}

ReviewRepository repositoryWith(RecordingAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter;

  return ReviewRepository(dio);
}

void main() {
  test('list asks for one page of a cafe and reads it', () async {
    final adapter = RecordingAdapter(
      body: {
        'data': [
          {
            'id': 7,
            'cafe_id': 12,
            'rating': 4,
            'comment': null,
            'user': {'username': 'ayu'},
            'is_mine': false,
            'created_at': '2026-11-10T03:00:00+00:00',
            'updated_at': '2026-11-10T03:00:00+00:00',
          },
        ],
        'meta': {'current_page': 2, 'last_page': 3, 'per_page': 10, 'total': 25},
      },
    );

    final page = await repositoryWith(adapter).list(12, page: 2, perPage: 10);

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.path, '/cafes/12/reviews');
    expect(request.queryParameters, {'page': 2, 'per_page': 10});
    expect(page.items.single.rating, 4);
    expect(page.currentPage, 2);
    expect(page.hasMore, isTrue);
  });

  test('create posts the rating and the text', () async {
    final adapter = RecordingAdapter(status: 201, body: savedBody(comment: 'Enak'));

    final saved = await repositoryWith(adapter).create(12, rating: 5, comment: 'Enak');

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/cafes/12/reviews');
    expect(request.data, {'rating': 5, 'comment': 'Enak'});
    expect(saved.review.comment, 'Enak');
    expect(saved.ratingCount, 1);
  });

  test('create without a text sends no text', () async {
    final adapter = RecordingAdapter(status: 201, body: savedBody());

    await repositoryWith(adapter).create(12, rating: 3);

    expect(adapter.requests.single.data, {'rating': 3});
  });

  test('update puts to the review', () async {
    final adapter = RecordingAdapter(body: savedBody(rating: 2));

    final saved = await repositoryWith(adapter).update(7, rating: 2, comment: 'Berubah');

    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/reviews/7');
    expect(request.data, {'rating': 2, 'comment': 'Berubah'});
    expect(saved.review.rating, 2);
  });

  test('delete sends a DELETE and accepts the empty answer', () async {
    final adapter = RecordingAdapter(status: 204);

    await repositoryWith(adapter).delete(7);

    final request = adapter.requests.single;
    expect(request.method, 'DELETE');
    expect(request.path, '/reviews/7');
  });

  test('a refusal becomes an ApiError with its code and details', () async {
    final adapter = RecordingAdapter(
      status: 409,
      body: {
        'message': 'You already reviewed this place.',
        'code': 'REVIEW_ALREADY_EXISTS',
        'details': {'review_id': 7},
      },
    );

    await expectLater(
      repositoryWith(adapter).create(12, rating: 5),
      throwsA(
        isA<ApiError>()
            .having((error) => error.code, 'code', 'REVIEW_ALREADY_EXISTS')
            .having((error) => error.statusCode, 'statusCode', 409)
            .having((error) => error.details['review_id'], 'details', 7),
      ),
    );
  });
}
