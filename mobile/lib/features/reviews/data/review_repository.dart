import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'review_models.dart';

class ReviewRepository {
  ReviewRepository(this._dio);

  final Dio _dio;

  /// A cafe's reviews, newest first.
  Future<ReviewPage> list(int cafeId, {int page = 1, int perPage = 10}) {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/cafes/$cafeId/reviews',
        queryParameters: {'page': page, 'per_page': perPage},
      );

      return ReviewPage.fromJson(response.data!);
    });
  }

  /// Writes the user's review of a cafe. They must have checked in there.
  Future<ReviewSaved> create(int cafeId, {required int rating, String? comment}) {
    return guardApi(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/cafes/$cafeId/reviews',
        data: {'rating': rating, 'comment': ?comment},
      );

      return ReviewSaved.fromJson(response.data!['data'] as Map<String, dynamic>);
    });
  }

  /// Replaces the rating and the text. Leaving [comment] out removes the text.
  Future<ReviewSaved> update(int reviewId, {required int rating, String? comment}) {
    return guardApi(() async {
      final response = await _dio.put<Map<String, dynamic>>(
        '/reviews/$reviewId',
        data: {'rating': rating, 'comment': ?comment},
      );

      return ReviewSaved.fromJson(response.data!['data'] as Map<String, dynamic>);
    });
  }

  Future<void> delete(int reviewId) {
    return guardApi(() async {
      await _dio.delete<void>('/reviews/$reviewId');
    });
  }
}

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepository(ref.watch(dioProvider));
});
