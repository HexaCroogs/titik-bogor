import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';

DioException dioError({int? status, Object? data}) {
  final options = RequestOptions(path: '/x');

  return DioException(
    requestOptions: options,
    type: status == null ? DioExceptionType.connectionError : DioExceptionType.badResponse,
    response: status == null
        ? null
        : Response<Object?>(requestOptions: options, statusCode: status, data: data),
  );
}

void main() {
  test('maps the API error envelope', () {
    final error = ApiError.fromDio(
      dioError(
        status: 401,
        data: {'message': 'The email or password is incorrect.', 'code': 'INVALID_CREDENTIALS'},
      ),
    );

    expect(error.code, 'INVALID_CREDENTIALS');
    expect(error.message, 'The email or password is incorrect.');
    expect(error.statusCode, 401);
    expect(error.isUnauthenticated, isFalse);
  });

  test('maps validation errors per field', () {
    final error = ApiError.fromDio(
      dioError(
        status: 422,
        data: {
          'message': 'The given data was invalid.',
          'code': 'VALIDATION_FAILED',
          'errors': {
            'username': ['The username has already been taken.'],
          },
        },
      ),
    );

    expect(error.code, 'VALIDATION_FAILED');
    expect(error.fieldError('username'), 'The username has already been taken.');
    expect(error.fieldError('email'), isNull);
  });

  test('flags a rejected token as unauthenticated', () {
    final error = ApiError.fromDio(
      dioError(status: 401, data: {'message': 'Unauthenticated.', 'code': 'UNAUTHENTICATED'}),
    );

    expect(error.isUnauthenticated, isTrue);
  });

  test('treats a missing response as a network error', () {
    final error = ApiError.fromDio(dioError());

    expect(error.isNetworkError, isTrue);
    expect(error.code, 'NETWORK_ERROR');
  });

  test('does not trust a response that is not our envelope', () {
    final error = ApiError.fromDio(dioError(status: 502, data: '<html>Bad gateway</html>'));

    expect(error.code, 'UNKNOWN');
    expect(error.statusCode, 502);
  });

  test('keeps the details the API attaches to an error', () {
    final error = ApiError.fromDio(
      dioError(
        status: 422,
        data: {
          'message': 'You are too far from this place to check in.',
          'code': 'CHECKIN_OUT_OF_RANGE',
          'details': {'distance_m': 312, 'radius_m': 100},
        },
      ),
    );

    expect(error.code, 'CHECKIN_OUT_OF_RANGE');
    expect(error.details['distance_m'], 312);
    expect(error.details['radius_m'], 100);
  });
}
