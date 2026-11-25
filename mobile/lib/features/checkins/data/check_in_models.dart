import '../../gamification/data/gamification_models.dart';

/// The outcome of a successful check-in.
class CheckInResult {
  const CheckInResult({
    required this.id,
    required this.cafeId,
    required this.cafeName,
    required this.distanceM,
    required this.pointsAwarded,
    required this.totalPoints,
    this.rankBefore,
    this.rankAfter,
    this.newBadges = const [],
  });

  factory CheckInResult.fromJson(Map<String, dynamic> json) {
    final cafe = json['cafe'] as Map<String, dynamic>;
    final rank = json['rank'];

    return CheckInResult(
      id: json['id'] as int,
      cafeId: cafe['id'] as int,
      cafeName: cafe['name'] as String,
      distanceM: json['distance_m'] as int,
      pointsAwarded: json['points_awarded'] as int,
      totalPoints: json['total_points'] as int,
      rankBefore: rank is Map<String, dynamic> ? rank['before'] as int? : null,
      rankAfter: rank is Map<String, dynamic> ? rank['after'] as int? : null,
      newBadges: [
        for (final badge in (json['new_badges'] as List<dynamic>? ?? const []))
          BadgeSummary.fromJson(badge as Map<String, dynamic>),
      ],
    );
  }

  final int id;
  final int cafeId;
  final String cafeName;
  final int distanceM;
  final int pointsAwarded;

  /// The user's points after this check-in.
  final int totalPoints;

  /// Leaderboard position before and after (null before the first points).
  final int? rankBefore;
  final int? rankAfter;

  /// Badges this check-in unlocked.
  final List<BadgeSummary> newBadges;
}

/// One line of the user's check-in history.
class CheckInEntry {
  const CheckInEntry({
    required this.id,
    required this.cafeId,
    required this.cafeName,
    required this.checkInDate,
    required this.pointsAwarded,
  });

  factory CheckInEntry.fromJson(Map<String, dynamic> json) {
    final cafe = json['cafe'] as Map<String, dynamic>;

    return CheckInEntry(
      id: json['id'] as int,
      cafeId: cafe['id'] as int,
      cafeName: cafe['name'] as String,
      checkInDate: json['check_in_date'] as String,
      pointsAwarded: json['points_awarded'] as int,
    );
  }

  final int id;
  final int cafeId;
  final String cafeName;

  /// The day it counts for, like "2026-11-10" (Jakarta time).
  final String checkInDate;
  final int pointsAwarded;
}

class CheckInPage {
  const CheckInPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  factory CheckInPage.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] as Map<String, dynamic>;

    return CheckInPage(
      items: (json['data'] as List<dynamic>)
          .map((item) => CheckInEntry.fromJson(item as Map<String, dynamic>))
          .toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      total: meta['total'] as int,
    );
  }

  final List<CheckInEntry> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;
}
