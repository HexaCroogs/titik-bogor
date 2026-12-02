import 'package:dio/dio.dart';

/// One error type for everything the API (or the network) can throw at us.
class ApiError implements Exception {
  const ApiError({
    required this.message,
    required this.code,
    this.statusCode,
    this.fieldErrors = const {},
    this.details = const {},
  });

  /// Builds an [ApiError] from a failed Dio request, following the
  /// `{ message, code, errors?, details? }` envelope our API uses.
  factory ApiError.fromDio(DioException e) {
    final response = e.response;
    final data = response?.data;

    if (response != null && data is Map<String, dynamic> && data['code'] is String) {
      final fields = <String, List<String>>{};
      final rawErrors = data['errors'];

      if (rawErrors is Map<String, dynamic>) {
        rawErrors.forEach((field, messages) {
          if (messages is List) {
            fields[field] = messages.map((m) => m.toString()).toList();
          }
        });
      }

      final rawDetails = data['details'];

      return ApiError(
        message: (data['message'] as String?) ?? 'Permintaan gagal. Coba lagi.',
        code: data['code'] as String,
        statusCode: response.statusCode,
        fieldErrors: fields,
        details: rawDetails is Map<String, dynamic> ? rawDetails : const {},
      );
    }

    if (response != null) {
      return ApiError(
        message: 'Jawaban server tidak terduga. Coba lagi nanti.',
        code: 'UNKNOWN',
        statusCode: response.statusCode,
      );
    }

    return const ApiError(
      message: 'Tidak bisa terhubung ke server. Periksa koneksimu, lalu coba lagi.',
      code: 'NETWORK_ERROR',
    );
  }

  final String message;
  final String code;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  /// Extra facts the API attaches to some errors, e.g. `distance_m` and `radius_m`.
  final Map<String, dynamic> details;

  /// The token is missing, invalid, expired or revoked.
  bool get isUnauthenticated => code == 'UNAUTHENTICATED';

  bool get isNetworkError => code == 'NETWORK_ERROR';

  /// First validation message for [field], if any.
  String? fieldError(String field) {
    final messages = fieldErrors[field];
    return (messages == null || messages.isEmpty) ? null : messages.first;
  }

  @override
  String toString() => 'ApiError($code: $message)';
}

/// Runs an API call and converts Dio failures into [ApiError].
Future<T> guardApi<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    throw ApiError.fromDio(e);
  }
}
