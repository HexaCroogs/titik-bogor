import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'notification_models.dart';

class NotificationRepository {
  NotificationRepository(this._dio);

  final Dio _dio;

  /// One page of the inbox, newest first.
  Future<InboxPage> list({int page = 1, int perPage = 20}) {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/notifications',
        queryParameters: {'page': page, 'per_page': perPage},
      );

      return InboxPage.fromJson(response.data!);
    });
  }

  /// How many notifications are unread, for the dot on the bell.
  Future<int> unreadCount() {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>('/notifications/unread-count');
      final data = response.data!['data'] as Map<String, dynamic>;

      return data['count'] as int;
    });
  }

  Future<void> markRead(String id) {
    return guardApi(() async {
      await _dio.post<void>('/notifications/$id/read');
    });
  }

  Future<void> markAllRead() {
    return guardApi(() async {
      await _dio.post<void>('/notifications/read-all');
    });
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(dioProvider));
});
