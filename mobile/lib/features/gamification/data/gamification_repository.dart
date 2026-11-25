import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'gamification_models.dart';

class GamificationRepository {
  GamificationRepository(this._dio);

  final Dio _dio;

  Future<Leaderboard> leaderboard() {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>('/leaderboard');

      return Leaderboard.fromJson(response.data!);
    });
  }

  Future<BadgeCollection> badges() {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>('/badges');

      return BadgeCollection.fromJson(response.data!);
    });
  }
}

final gamificationRepositoryProvider = Provider<GamificationRepository>((ref) {
  return GamificationRepository(ref.watch(dioProvider));
});

/// The leaderboard. Reloaded whenever a check-in changes the points.
final leaderboardProvider = FutureProvider.autoDispose<Leaderboard>((ref) {
  return ref.watch(gamificationRepositoryProvider).leaderboard();
});

/// The user's badges and progress. Reloaded after a check-in.
final badgesProvider = FutureProvider.autoDispose<BadgeCollection>((ref) {
  return ref.watch(gamificationRepositoryProvider).badges();
});
