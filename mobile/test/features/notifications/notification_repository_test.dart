import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/notifications/data/notification_repository.dart';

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

NotificationRepository repositoryWith(RecordingAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter;

  return NotificationRepository(dio);
}

void main() {
  test('list asks for one page and reads it with the unread count', () async {
    final adapter = RecordingAdapter(
      body: {
        'data': [
          {
            'id': 'a',
            'kind': 'badge',
            'title': 'Badge baru: Pengulas',
            'body': '3 ulasan',
            'params': {'badge_code': 'reviewer', 'badge_icon': 'x'},
            'read': false,
            'read_at': null,
            'created_at': '2026-11-29T10:00:00+00:00',
          },
        ],
        'meta': {'current_page': 2, 'last_page': 3, 'per_page': 20, 'total': 45},
        'unread_count': 4,
      },
    );

    final page = await repositoryWith(adapter).list(page: 2, perPage: 20);

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.path, '/notifications');
    expect(request.queryParameters, {'page': 2, 'per_page': 20});
    expect(page.items.single.kind, 'badge');
    expect(page.unreadCount, 4);
    expect(page.hasMore, isTrue);
  });

  test('unreadCount reads the count', () async {
    final adapter = RecordingAdapter(body: {'data': {'count': 3}});

    final count = await repositoryWith(adapter).unreadCount();

    expect(adapter.requests.single.path, '/notifications/unread-count');
    expect(count, 3);
  });

  test('markRead posts to the notification', () async {
    final adapter = RecordingAdapter(body: {'data': <String, dynamic>{}});

    await repositoryWith(adapter).markRead('9d3f6c1e-6c1a-4b1e-9d0a-2f6d8f0c7a11');

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/notifications/9d3f6c1e-6c1a-4b1e-9d0a-2f6d8f0c7a11/read');
  });

  test('markAllRead posts and accepts the empty answer', () async {
    final adapter = RecordingAdapter(status: 204);

    await repositoryWith(adapter).markAllRead();

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/notifications/read-all');
  });

  test('a refusal becomes an ApiError', () async {
    final adapter = RecordingAdapter(
      status: 404,
      body: {'message': 'Resource not found.', 'code': 'NOT_FOUND'},
    );

    await expectLater(
      repositoryWith(adapter).markRead('x'),
      throwsA(isA<ApiError>().having((error) => error.code, 'code', 'NOT_FOUND')),
    );
  });
}
