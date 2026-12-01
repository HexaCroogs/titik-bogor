import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/push/data/device_repository.dart';

/// Answers every request with [status] and remembers the requests.
class RecordingAdapter implements HttpClientAdapter {
  RecordingAdapter({this.status = 204});

  final int status;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    return ResponseBody.fromString(
      status == 204 ? '' : jsonEncode({'message': 'Server error.', 'code': 'SERVER_ERROR'}),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

DeviceRepository repositoryWith(RecordingAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter;

  return DeviceRepository(dio);
}

void main() {
  test('register posts the token and the platform', () async {
    final adapter = RecordingAdapter();

    await repositoryWith(adapter).register('token-abc');

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/me/devices');
    expect(request.data, {'token': 'token-abc', 'platform': 'android'});
  });

  test('unregister sends a delete with the token', () async {
    final adapter = RecordingAdapter();

    await repositoryWith(adapter).unregister('token-abc');

    final request = adapter.requests.single;
    expect(request.method, 'DELETE');
    expect(request.path, '/me/devices');
    expect(request.data, {'token': 'token-abc'});
  });

  test('a server error becomes an ApiError', () async {
    final repository = repositoryWith(RecordingAdapter(status: 500));

    await expectLater(repository.register('token-abc'), throwsA(isA<ApiError>()));
    await expectLater(repository.unregister('token-abc'), throwsA(isA<ApiError>()));
  });
}
