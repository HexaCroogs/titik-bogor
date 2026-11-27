import '../../gamification/data/gamification_models.dart';

/// The longest review text the server accepts, in characters.
const reviewMaxLength = 500;

/// One review of a cafe.
class Review {
  const Review({
    required this.id,
    required this.cafeId,
    required this.rating,
    required this.isMine,
    this.comment,
    this.username,
    this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final createdAt = json['created_at'] as String?;

    return Review(
      id: json['id'] as int,
      cafeId: json['cafe_id'] as int,
      rating: json['rating'] as int,
      isMine: json['is_mine'] as bool,
      comment: json['comment'] as String?,
      username: user is Map<String, dynamic> ? user['username'] as String? : null,
      createdAt: createdAt == null ? null : DateTime.tryParse(createdAt),
    );
  }

  final int id;
  final int cafeId;

  /// A whole number from 1 to 5.
  final int rating;

  /// Whether the signed-in user wrote it.
  final bool isMine;

  /// Null when the author only gave stars.
  final String? comment;

  /// The author's username. The server never sends a name or an email.
  final String? username;

  final DateTime? createdAt;
}

class ReviewPage {
  const ReviewPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  factory ReviewPage.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] as Map<String, dynamic>;

    return ReviewPage(
      items: (json['data'] as List<dynamic>)
          .map((item) => Review.fromJson(item as Map<String, dynamic>))
          .toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      total: meta['total'] as int,
    );
  }

  final List<Review> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;
}

/// What the server answers after a review is written or edited.
class ReviewSaved {
  const ReviewSaved({
    required this.review,
    required this.ratingAvg,
    required this.ratingCount,
    this.newBadges = const [],
  });

  factory ReviewSaved.fromJson(Map<String, dynamic> json) {
    final cafe = json['cafe'] as Map<String, dynamic>;

    return ReviewSaved(
      review: Review.fromJson(json),
      ratingAvg: (cafe['rating_avg'] as num).toDouble(),
      ratingCount: cafe['rating_count'] as int,
      newBadges: [
        for (final badge in (json['new_badges'] as List<dynamic>? ?? const []))
          BadgeSummary.fromJson(badge as Map<String, dynamic>),
      ],
    );
  }

  final Review review;

  /// The cafe's new rating, after this review.
  final double ratingAvg;
  final int ratingCount;

  /// Badges this review unlocked.
  final List<BadgeSummary> newBadges;
}

/// What the user can do about reviews on one cafe, from the cafe detail.
class ReviewAccess {
  const ReviewAccess({this.canReview = false, this.myReview});

  factory ReviewAccess.fromJson(Map<String, dynamic> json) {
    final mine = json['my_review'];

    return ReviewAccess(
      canReview: json['can_review'] as bool,
      myReview: mine is Map<String, dynamic> ? Review.fromJson(mine) : null,
    );
  }

  /// True once the user has checked in here: they can then write or edit a review.
  final bool canReview;

  final Review? myReview;
}
