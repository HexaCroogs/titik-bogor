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
    );
  }

  final int id;
  final String name;
  final String username;
  final String email;
  final String role;
  final int totalPoints;
  final int totalCheckins;

  bool get isAdmin => role == 'admin';
}
