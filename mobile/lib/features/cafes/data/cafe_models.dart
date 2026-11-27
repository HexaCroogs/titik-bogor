import '../../reviews/data/review_models.dart';

class CafeCategory {
  const CafeCategory({required this.id, required this.name, required this.slug});

  factory CafeCategory.fromJson(Map<String, dynamic> json) {
    return CafeCategory(
      id: json['id'] as int,
      name: json['name'] as String,
      slug: json['slug'] as String,
    );
  }

  final int id;
  final String name;
  final String slug;
}

/// A cafe as shown in lists.
class Cafe {
  const Cafe({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.ratingAvg,
    required this.ratingCount,
    this.address,
    this.distanceM,
  });

  factory Cafe.fromJson(Map<String, dynamic> json) {
    return Cafe(
      id: json['id'] as int,
      name: json['name'] as String,
      category: CafeCategory.fromJson(json['category'] as Map<String, dynamic>),
      address: json['address'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      ratingAvg: (json['rating_avg'] as num).toDouble(),
      ratingCount: json['rating_count'] as int,
      distanceM: json['distance_m'] as int?,
    );
  }

  final int id;
  final String name;
  final CafeCategory category;
  final String? address;
  final double latitude;
  final double longitude;
  final double ratingAvg;
  final int ratingCount;

  /// Meters from the position that was sent with the request, if any.
  final int? distanceM;

  bool get hasRatings => ratingCount > 0;
}

/// The check-in rules for one cafe, as the server states them.
class CheckInRules {
  const CheckInRules({
    required this.radiusM,
    required this.points,
    required this.checkedInToday,
  });

  factory CheckInRules.fromJson(Map<String, dynamic> json) {
    return CheckInRules(
      radiusM: json['radius_m'] as int,
      points: json['points'] as int,
      checkedInToday: json['checked_in_today'] as bool,
    );
  }

  final int radiusM;
  final int points;
  final bool checkedInToday;
}

/// Everything about one cafe.
class CafeDetail extends Cafe {
  const CafeDetail({
    required super.id,
    required super.name,
    required super.category,
    required super.latitude,
    required super.longitude,
    required super.ratingAvg,
    required super.ratingCount,
    super.address,
    super.distanceM,
    this.description,
    this.phone,
    this.website,
    this.openingHours,
    this.checkIn,
    this.review = const ReviewAccess(),
  });

  factory CafeDetail.fromJson(Map<String, dynamic> json) {
    final base = Cafe.fromJson(json);
    final rules = json['check_in'];
    final review = json['review'];

    return CafeDetail(
      id: base.id,
      name: base.name,
      category: base.category,
      address: base.address,
      latitude: base.latitude,
      longitude: base.longitude,
      ratingAvg: base.ratingAvg,
      ratingCount: base.ratingCount,
      distanceM: base.distanceM,
      description: json['description'] as String?,
      phone: json['phone'] as String?,
      website: json['website'] as String?,
      openingHours: json['opening_hours'] as String?,
      checkIn: rules is Map<String, dynamic> ? CheckInRules.fromJson(rules) : null,
      review: review is Map<String, dynamic> ? ReviewAccess.fromJson(review) : const ReviewAccess(),
    );
  }

  final String? description;
  final String? phone;
  final String? website;

  /// As stored, in OpenStreetMap syntax, e.g. "Mo-Su 08:00-22:00".
  final String? openingHours;

  /// The check-in radius, points and whether the user already checked in today.
  final CheckInRules? checkIn;

  /// Whether the user can review this cafe, and their own review if they did.
  final ReviewAccess review;
}

/// The smallest record a map pin needs.
class CafeMarker {
  const CafeMarker({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.categoryId,
  });

  factory CafeMarker.fromJson(Map<String, dynamic> json) {
    return CafeMarker(
      id: json['id'] as int,
      name: json['name'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      categoryId: json['category_id'] as int,
    );
  }

  final int id;
  final String name;
  final double latitude;
  final double longitude;
  final int categoryId;
}

class CafePage {
  const CafePage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  factory CafePage.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] as Map<String, dynamic>;

    return CafePage(
      items: (json['data'] as List<dynamic>)
          .map((item) => Cafe.fromJson(item as Map<String, dynamic>))
          .toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      total: meta['total'] as int,
    );
  }

  final List<Cafe> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;
}
