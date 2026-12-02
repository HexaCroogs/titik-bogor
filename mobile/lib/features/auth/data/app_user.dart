import '../../../core/utils/format.dart';

/// The signed-in user, as returned by the API's `MeResource`.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.role,
    required this.totalPoints,
    required this.totalCheckins,
    this.rank,
    this.badgesCount = 0,
    this.createdAt,
    this.emailVerified = true,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int,
      name: json['name'] as String,
      username: json['username'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      totalPoints: json['total_points'] as int,
      totalCheckins: json['total_checkins'] as int,
      rank: json['rank'] as int?,
      badgesCount: (json['badges_count'] as int?) ?? 0,
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '')?.toLocal(),
      // An older server does not send this: nobody is asked to verify then.
      emailVerified: (json['email_verified'] as bool?) ?? true,
    );
  }

  final int id;
  final String name;
  final String username;
  final String email;
  final String role;
  final int totalPoints;
  final int totalCheckins;

  /// Position on the leaderboard (1 is the best), or null if not ranked yet.
  final int? rank;
  final int badgesCount;
  final DateTime? createdAt;

  /// Whether the email address was confirmed with the emailed code.
  final bool emailVerified;

  bool get isAdmin => role == 'admin';

  /// Two letters for avatars, e.g. "MF".
  String get initials => initialsOf(name);
}
