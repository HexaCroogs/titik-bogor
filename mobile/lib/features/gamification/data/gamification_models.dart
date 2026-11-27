/// One row of the leaderboard.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    required this.totalPoints,
    required this.totalCheckins,
    required this.isMe,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;

    return LeaderboardEntry(
      rank: json['rank'] as int,
      userId: user['id'] as int,
      username: user['username'] as String,
      totalPoints: json['total_points'] as int,
      totalCheckins: json['total_checkins'] as int,
      isMe: json['is_me'] as bool,
    );
  }

  final int rank;
  final int userId;
  final String username;
  final int totalPoints;
  final int totalCheckins;
  final bool isMe;
}

/// The signed-in user's own position, even when outside the top list.
class LeaderboardMe {
  const LeaderboardMe({required this.rank, required this.totalPoints, required this.totalCheckins});

  factory LeaderboardMe.fromJson(Map<String, dynamic> json) {
    return LeaderboardMe(
      rank: json['rank'] as int,
      totalPoints: json['total_points'] as int,
      totalCheckins: json['total_checkins'] as int,
    );
  }

  final int rank;
  final int totalPoints;
  final int totalCheckins;
}

class Leaderboard {
  const Leaderboard({
    required this.entries,
    required this.me,
    required this.total,
    required this.size,
  });

  factory Leaderboard.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] as Map<String, dynamic>;
    final me = meta['me'];

    return Leaderboard(
      entries: (json['data'] as List<dynamic>)
          .map((entry) => LeaderboardEntry.fromJson(entry as Map<String, dynamic>))
          .toList(),
      me: me is Map<String, dynamic> ? LeaderboardMe.fromJson(me) : null,
      total: meta['total'] as int,
      size: meta['size'] as int,
    );
  }

  final List<LeaderboardEntry> entries;

  /// Null when the user is not ranked (no points yet).
  final LeaderboardMe? me;

  /// How many people are ranked in total.
  final int total;

  /// How many the board shows (50).
  final int size;
}

class BadgeProgress {
  const BadgeProgress({required this.current, required this.target});

  final int current;
  final int target;

  double get ratio => target <= 0 ? 0 : (current / target).clamp(0.0, 1.0).toDouble();
}

/// A badge with the user's status, for the badge screen.
class BadgeInfo {
  const BadgeInfo({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.icon,
    required this.earned,
    this.earnedAt,
    this.progress,
  });

  factory BadgeInfo.fromJson(Map<String, dynamic> json) {
    final progress = json['progress'];
    final earnedAt = json['earned_at'] as String?;

    return BadgeInfo(
      id: json['id'] as int,
      code: json['code'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      icon: json['icon'] as String,
      earned: json['earned'] as bool,
      earnedAt: earnedAt == null ? null : DateTime.parse(earnedAt),
      progress: progress is Map<String, dynamic>
          ? BadgeProgress(current: progress['current'] as int, target: progress['target'] as int)
          : null,
    );
  }

  final int id;
  final String code;
  final String name;
  final String description;
  final String icon;
  final bool earned;
  final DateTime? earnedAt;

  /// Null for badges without a counter, like "Top 10".
  final BadgeProgress? progress;
}

class BadgeCollection {
  const BadgeCollection({required this.badges, required this.earned, required this.total});

  factory BadgeCollection.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] as Map<String, dynamic>;

    return BadgeCollection(
      badges: (json['data'] as List<dynamic>)
          .map((badge) => BadgeInfo.fromJson(badge as Map<String, dynamic>))
          .toList(),
      earned: meta['earned'] as int,
      total: meta['total'] as int,
    );
  }

  final List<BadgeInfo> badges;
  final int earned;
  final int total;
}

/// The order the badge screen shows: earned badges first, the one earned most
/// recently on top, then the locked badges in the order the server sent them.
/// Every refresh gives the same order, so a badge that was just unlocked moves up
/// and stays there.
List<BadgeInfo> sortBadgesForDisplay(List<BadgeInfo> badges) {
  final indexed = badges.indexed.toList();

  indexed.sort((a, b) {
    final (indexA, badgeA) = a;
    final (indexB, badgeB) = b;

    if (badgeA.earned != badgeB.earned) return badgeA.earned ? -1 : 1;

    if (badgeA.earned) {
      final newestFirst = _earnedTime(badgeB).compareTo(_earnedTime(badgeA));

      if (newestFirst != 0) return newestFirst;
    }

    // Same group, same time: keep the server's order.
    return indexA.compareTo(indexB);
  });

  return [for (final (_, badge) in indexed) badge];
}

/// A badge without a date counts as the oldest one.
DateTime _earnedTime(BadgeInfo badge) {
  return badge.earnedAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

/// A badge just unlocked by a check-in.
class BadgeSummary {
  const BadgeSummary({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.icon,
  });

  factory BadgeSummary.fromJson(Map<String, dynamic> json) {
    return BadgeSummary(
      id: json['id'] as int,
      code: json['code'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      icon: json['icon'] as String,
    );
  }

  final int id;
  final String code;
  final String name;
  final String description;
  final String icon;
}
