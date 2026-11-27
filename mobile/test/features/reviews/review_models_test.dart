import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/features/cafes/data/cafe_models.dart';
import 'package:titik_bogor/features/reviews/data/review_models.dart';

Map<String, dynamic> reviewJson({
  int id = 7,
  int rating = 5,
  String? comment = 'Enak dan nyaman',
  bool isMine = false,
  Object? user = const {'username': 'ayu'},
}) {
  return {
    'id': id,
    'cafe_id': 12,
    'rating': rating,
    'comment': comment,
    'user': user,
    'is_mine': isMine,
    'created_at': '2026-11-10T03:00:00+00:00',
    'updated_at': '2026-11-10T03:00:00+00:00',
  };
}

void main() {
  group('Review', () {
    test('reads everything the server sends', () {
      final review = Review.fromJson(reviewJson(isMine: true));

      expect(review.id, 7);
      expect(review.cafeId, 12);
      expect(review.rating, 5);
      expect(review.comment, 'Enak dan nyaman');
      expect(review.username, 'ayu');
      expect(review.isMine, isTrue);
      expect(review.createdAt, DateTime.utc(2026, 11, 10, 3));
    });

    test('a review with only stars has no comment', () {
      final review = Review.fromJson(reviewJson(comment: null));

      expect(review.comment, isNull);
    });

    test('a missing author is left empty instead of failing', () {
      final review = Review.fromJson(reviewJson(user: null));

      expect(review.username, isNull);
    });
  });

  group('ReviewPage', () {
    test('reads the reviews and the paging', () {
      final page = ReviewPage.fromJson({
        'data': [reviewJson(id: 2), reviewJson(id: 1)],
        'meta': {'current_page': 1, 'last_page': 3, 'per_page': 10, 'total': 25},
      });

      expect(page.items.map((review) => review.id), [2, 1]);
      expect(page.total, 25);
      expect(page.hasMore, isTrue);
    });

    test('the last page has no more', () {
      final page = ReviewPage.fromJson({
        'data': [reviewJson()],
        'meta': {'current_page': 3, 'last_page': 3, 'per_page': 10, 'total': 21},
      });

      expect(page.hasMore, isFalse);
    });
  });

  group('ReviewSaved', () {
    test('reads the review, the cafe rating and the new badges', () {
      final saved = ReviewSaved.fromJson({
        ...reviewJson(isMine: true),
        'cafe': {'id': 12, 'rating_avg': 4.5, 'rating_count': 2},
        'new_badges': [
          {
            'id': 11,
            'code': 'reviewer',
            'name': 'Pengulas',
            'description': '3 ulasan',
            'icon': 'x',
          },
        ],
      });

      expect(saved.review.id, 7);
      expect(saved.ratingAvg, 4.5);
      expect(saved.ratingCount, 2);
      expect(saved.newBadges.single.code, 'reviewer');
    });

    test('a whole-number average arrives as an int and still reads as a double', () {
      final saved = ReviewSaved.fromJson({
        ...reviewJson(),
        'cafe': {'id': 12, 'rating_avg': 4, 'rating_count': 1},
        'new_badges': <dynamic>[],
      });

      expect(saved.ratingAvg, 4.0);
      expect(saved.newBadges, isEmpty);
    });
  });

  group('CafeDetail', () {
    Map<String, dynamic> detailJson({Object? review}) {
      return {
        'id': 12,
        'name': 'Bean Spot',
        'category': {'id': 1, 'name': 'Kafe', 'slug': 'kafe'},
        'address': null,
        'latitude': -6.5953,
        'longitude': 106.7948,
        'rating_avg': 0,
        'rating_count': 0,
        'distance_m': null,
        'description': null,
        'phone': null,
        'website': null,
        'opening_hours': null,
        'review': ?review,
      };
    }

    test('reads whether the user can review and their own review', () {
      final detail = CafeDetail.fromJson(
        detailJson(
          review: {'can_review': true, 'my_review': reviewJson(isMine: true)},
        ),
      );

      expect(detail.review.canReview, isTrue);
      expect(detail.review.myReview?.id, 7);
    });

    test('has no own review until the user wrote one', () {
      final detail = CafeDetail.fromJson(
        detailJson(review: {'can_review': true, 'my_review': null}),
      );

      expect(detail.review.canReview, isTrue);
      expect(detail.review.myReview, isNull);
    });

    test('an answer without a review block means the user cannot review', () {
      final detail = CafeDetail.fromJson(detailJson());

      expect(detail.review.canReview, isFalse);
      expect(detail.review.myReview, isNull);
    });
  });
}
