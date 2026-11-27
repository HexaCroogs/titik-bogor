import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/gamification/data/gamification_models.dart';
import 'package:titik_bogor/features/reviews/data/review_models.dart';
import 'package:titik_bogor/features/reviews/data/review_repository.dart';

/// The badge a third review unlocks.
const pengulasBadge = BadgeSummary(
  id: 11,
  code: 'reviewer',
  name: 'Pengulas',
  description: '3 ulasan',
  icon: '\u{270D}\u{FE0F}',
);

Review makeReview(
  int id, {
  String username = 'ayu',
  int rating = 5,
  String? comment,
  bool isMine = false,
  DateTime? createdAt,
}) {
  return Review(
    id: id,
    cafeId: 1,
    rating: rating,
    comment: comment,
    username: username,
    isMine: isMine,
    createdAt: createdAt ?? DateTime.utc(2026, 11, 10, 3),
  );
}

ReviewPage reviewPage(List<Review> items, {int page = 1, int lastPage = 1, int? total}) {
  return ReviewPage(
    items: items,
    currentPage: page,
    lastPage: lastPage,
    total: total ?? items.length,
  );
}

class FakeReviewRepository extends Fake implements ReviewRepository {
  FakeReviewRepository({
    this.pages = const [],
    this.failFirstList = false,
    this.saveError,
    this.newBadges = const [],
  });

  /// Page n of the reviews is `pages[n - 1]`. No pages means no reviews.
  final List<ReviewPage> pages;
  bool failFirstList;

  /// Makes writing, editing and deleting fail with this error.
  final ApiError? saveError;

  /// Badges that writing a review unlocks.
  final List<BadgeSummary> newBadges;

  /// One entry per call, so tests can check what was sent.
  final List<Map<String, Object?>> created = [];
  final List<Map<String, Object?>> updated = [];
  final List<int> deleted = [];
  int listCalls = 0;

  @override
  Future<ReviewPage> list(int cafeId, {int page = 1, int perPage = 10}) async {
    listCalls++;

    if (failFirstList) {
      failFirstList = false;
      throw const ApiError(message: 'Server error.', code: 'SERVER_ERROR', statusCode: 500);
    }

    if (pages.isEmpty) return reviewPage(const []);

    return pages[page - 1];
  }

  @override
  Future<ReviewSaved> create(int cafeId, {required int rating, String? comment}) async {
    if (saveError != null) throw saveError!;

    created.add({'cafeId': cafeId, 'rating': rating, 'comment': comment});

    return _saved(cafeId, 100, rating, comment);
  }

  @override
  Future<ReviewSaved> update(int reviewId, {required int rating, String? comment}) async {
    if (saveError != null) throw saveError!;

    updated.add({'id': reviewId, 'rating': rating, 'comment': comment});

    return _saved(1, reviewId, rating, comment);
  }

  @override
  Future<void> delete(int reviewId) async {
    if (saveError != null) throw saveError!;

    deleted.add(reviewId);
  }

  ReviewSaved _saved(int cafeId, int id, int rating, String? comment) {
    return ReviewSaved(
      review: Review(
        id: id,
        cafeId: cafeId,
        rating: rating,
        comment: comment,
        username: 'test_user',
        isMine: true,
        createdAt: DateTime.utc(2026, 11, 26, 3),
      ),
      ratingAvg: rating.toDouble(),
      ratingCount: 1,
      newBadges: newBadges,
    );
  }
}
