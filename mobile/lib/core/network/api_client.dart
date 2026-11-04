import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../config/app_config.dart';
import '../storage/token_storage.dart';

/// The single HTTP client for the whole app.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await ref.read(tokenStorageProvider).read();

        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }

        handler.next(options);
      },
      onError: (error, handler) async {
        final data = error.response?.data;
        final tokenRejected = error.response?.statusCode == 401 &&
            data is Map &&
            data['code'] == 'UNAUTHENTICATED';
        final handledByCaller = error.requestOptions.extra['handleExpiryLocally'] == true;

        // A rejected token anywhere in the app means the session is over:
        // clear it and let the auth controller sign the user out.
        if (tokenRejected && !handledByCaller) {
          await ref.read(tokenStorageProvider).clear();
          ref.invalidate(authControllerProvider);
        }

        handler.next(error);
      },
    ),
  );

  return dio;
});
