import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_models.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/checkins/data/check_in_repository.dart';
import 'package:titik_bogor/features/gamification/data/gamification_repository.dart';
import 'package:titik_bogor/features/gamification/presentation/badge_toast.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/features/reviews/data/review_models.dart';
import 'package:titik_bogor/features/reviews/data/review_repository.dart';

import '../../helpers/fakes.dart';
import '../../helpers/review_fakes.dart';

/// The one cafe of these tests. [mine] is the user's own review, if they wrote one.
CafeDetail cafeWith({
  bool canReview = true,
  Review? mine,
  int ratings = 0,
  double rating = 0,
}) {
  return CafeDetail(
    id: 1,
    name: 'Kopi Detail',
    category: const CafeCategory(id: 1, name: 'Kafe', slug: 'kafe'),
    address: 'Jalan Raya Pajajaran',
    latitude: -6.5953,
    longitude: 106.7948,
    ratingAvg: rating,
    ratingCount: ratings,
    checkIn: const CheckInRules(radiusM: 100, points: 10, checkedInToday: false),
    review: ReviewAccess(canReview: canReview, myReview: mine),
  );
}

typedef Fakes = ({
  FakeCafeRepository cafes,
  FakeReviewRepository reviews,
  FakeAuthRepository auth,
});

/// Starts the app and opens the detail of the one cafe in the list.
Future<Fakes> openDetail(
  WidgetTester tester, {
  required CafeDetail detail,
  FakeReviewRepository? reviews,
  FakeCheckInRepository? checkIns,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final fakes = (
    cafes: FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      details: {1: detail},
    ),
    reviews: reviews ?? FakeReviewRepository(),
    auth: FakeAuthRepository(),
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage('stored-token')),
        authRepositoryProvider.overrideWithValue(fakes.auth),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(fakes.cafes),
        reviewRepositoryProvider.overrideWithValue(fakes.reviews),
        checkInRepositoryProvider.overrideWithValue(checkIns ?? FakeCheckInRepository()),
        gamificationRepositoryProvider.overrideWithValue(FakeGamificationRepository()),
        // No position on the detail (so the fake cafe answers as it is), but the
        // phone gives one when a check-in asks for it.
        locationServiceProvider.overrideWithValue(
          FakeLocationService(
            currentStatus: LocationStatus.denied,
            requestResult: LocationStatus.granted,
          ),
        ),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.text('Kopi Satu'));
  await tester.pumpAndSettle();

  return fakes;
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Opens the review form from the "Tulis ulasan" button.
Future<void> openWriteSheet(WidgetTester tester) => tapKey(tester, 'write-review');

Finder starsIn(String key, IconData icon) {
  return find.descendant(of: find.byKey(Key(key)), matching: find.byIcon(icon));
}

const ayuReview = 'Enak dan nyaman';

void main() {
  group('the reviews on the cafe detail', () {
    testWidgets('a cafe without reviews invites the first one', (tester) async {
      final fakes = await openDetail(tester, detail: cafeWith());

      expect(find.text(AppStrings.reviewsTitle), findsOneWidget);
      expect(find.text(AppStrings.reviewsEmptyFirst), findsOneWidget);
      expect(find.byKey(const Key('write-review')), findsOneWidget);
      expect(find.byKey(const Key('review-needs-check-in')), findsNothing);

      // The count says there is nothing to load, so the server is not asked.
      expect(fakes.reviews.listCalls, 0);
    });

    testWidgets('someone who has not checked in sees why they cannot write one', (tester) async {
      await openDetail(tester, detail: cafeWith(canReview: false));

      expect(find.byKey(const Key('review-needs-check-in')), findsOneWidget);
      expect(find.text(AppStrings.reviewNeedsCheckIn), findsOneWidget);
      expect(find.text(AppStrings.reviewsEmptyOthers), findsOneWidget);
      expect(find.byKey(const Key('write-review')), findsNothing);
    });

    testWidgets('reviews show the author, the stars, the date and the text', (tester) async {
      final reviews = FakeReviewRepository(
        pages: [
          reviewPage([
            makeReview(1, username: 'ayu', rating: 5, comment: ayuReview),
            makeReview(2, username: 'budi', rating: 3),
          ]),
        ],
      );

      await openDetail(tester, detail: cafeWith(ratings: 2, rating: 4), reviews: reviews);

      expect(find.text('@ayu'), findsOneWidget);
      expect(find.text(ayuReview), findsOneWidget);
      expect(find.text('@budi'), findsOneWidget);
      expect(find.text('10 Nov 2026'), findsNWidgets(2));

      expect(starsIn('review-1', Icons.star_rounded), findsNWidgets(5));
      expect(starsIn('review-1', Icons.star_border_rounded), findsNothing);
      expect(starsIn('review-2', Icons.star_rounded), findsNWidgets(3));
      expect(starsIn('review-2', Icons.star_border_rounded), findsNWidgets(2));
    });

    testWidgets('the user\'s own review is pinned once, with an edit button', (tester) async {
      final mine = makeReview(9, username: 'test_user', rating: 4, comment: 'Mantap', isMine: true);
      final reviews = FakeReviewRepository(
        pages: [
          reviewPage([mine, makeReview(2, username: 'budi', comment: 'Oke')]),
        ],
      );

      await openDetail(tester, detail: cafeWith(ratings: 2, rating: 4, mine: mine), reviews: reviews);

      expect(find.byKey(const Key('my-review')), findsOneWidget);
      expect(find.text(AppStrings.yourReview), findsOneWidget);
      expect(find.text('Mantap'), findsOneWidget);
      expect(find.byKey(const Key('review-9')), findsNothing);
      expect(find.byKey(const Key('review-2')), findsOneWidget);
      expect(find.byKey(const Key('edit-review')), findsOneWidget);
      expect(find.byKey(const Key('write-review')), findsNothing);
    });

    testWidgets('more reviews can be loaded', (tester) async {
      final reviews = FakeReviewRepository(
        pages: [
          reviewPage([makeReview(1, username: 'ayu')], lastPage: 2, total: 2),
          reviewPage([makeReview(2, username: 'budi')], page: 2, lastPage: 2, total: 2),
        ],
      );

      await openDetail(tester, detail: cafeWith(ratings: 2, rating: 4), reviews: reviews);
      expect(find.text('@budi'), findsNothing);

      await tapKey(tester, 'reviews-more');

      expect(find.text('@ayu'), findsOneWidget);
      expect(find.text('@budi'), findsOneWidget);
      expect(find.byKey(const Key('reviews-more')), findsNothing);
    });

    testWidgets('a failed load can be tried again', (tester) async {
      final reviews = FakeReviewRepository(
        pages: [
          reviewPage([makeReview(1, username: 'ayu')]),
        ],
        failFirstList: true,
      );

      await openDetail(tester, detail: cafeWith(ratings: 1, rating: 5), reviews: reviews);
      expect(find.text(AppStrings.reviewsLoadError), findsOneWidget);

      await tapKey(tester, 'reviews-retry');

      expect(find.text('@ayu'), findsOneWidget);
      expect(find.text(AppStrings.reviewsLoadError), findsNothing);
    });
  });

  group('writing a review', () {
    testWidgets('stars and a text are sent, then the screens reload', (tester) async {
      final fakes = await openDetail(tester, detail: cafeWith());
      final detailCalls = fakes.cafes.detailCalls.length;

      await openWriteSheet(tester);
      expect(find.byKey(const Key('review-sheet')), findsOneWidget);
      expect(find.text(AppStrings.ratingHint), findsOneWidget);

      await tester.tap(find.byKey(const Key('star-4')));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.ratingLabel(4)), findsOneWidget);

      await tester.enterText(find.byKey(const Key('review-comment')), 'Nyaman untuk kerja');
      await tapKey(tester, 'review-submit');

      expect(fakes.reviews.created, [
        {'cafeId': 1, 'rating': 4, 'comment': 'Nyaman untuk kerja'},
      ]);
      expect(find.byKey(const Key('review-sheet')), findsNothing);
      expect(find.text(AppStrings.reviewSaved), findsOneWidget);
      expect(fakes.cafes.detailCalls.length, greaterThan(detailCalls));
    });

    testWidgets('the text is optional', (tester) async {
      final fakes = await openDetail(tester, detail: cafeWith());

      await openWriteSheet(tester);
      await tester.tap(find.byKey(const Key('star-5')));
      await tester.pumpAndSettle();
      await tapKey(tester, 'review-submit');

      expect(fakes.reviews.created, [
        {'cafeId': 1, 'rating': 5, 'comment': null},
      ]);
    });

    testWidgets('without stars nothing is sent', (tester) async {
      final fakes = await openDetail(tester, detail: cafeWith());

      await openWriteSheet(tester);
      await tapKey(tester, 'review-submit');

      expect(find.text(AppStrings.reviewRatingRequired), findsOneWidget);
      expect(find.byKey(const Key('review-sheet')), findsOneWidget);
      expect(fakes.reviews.created, isEmpty);
    });

    testWidgets('cancelling closes the form without sending anything', (tester) async {
      final fakes = await openDetail(tester, detail: cafeWith());

      await openWriteSheet(tester);
      await tester.tap(find.byKey(const Key('star-3')));
      await tapKey(tester, 'review-cancel');

      expect(find.byKey(const Key('review-sheet')), findsNothing);
      expect(fakes.reviews.created, isEmpty);
    });

    testWidgets('a refusal is explained and the form stays open', (tester) async {
      final reviews = FakeReviewRepository(
        saveError: const ApiError(
          message: 'Check in at this place before you review it.',
          code: 'REVIEW_REQUIRES_CHECK_IN',
          statusCode: 403,
        ),
      );
      await openDetail(tester, detail: cafeWith(), reviews: reviews);

      await openWriteSheet(tester);
      await tester.tap(find.byKey(const Key('star-5')));
      await tapKey(tester, 'review-submit');

      expect(find.text(AppStrings.reviewNeedsCheckInError), findsOneWidget);
      expect(find.byKey(const Key('review-sheet')), findsOneWidget);
    });

    testWidgets('a server error shows a message that can be tried again', (tester) async {
      final reviews = FakeReviewRepository(
        saveError: const ApiError(message: 'Server error.', code: 'SERVER_ERROR', statusCode: 500),
      );
      await openDetail(tester, detail: cafeWith(), reviews: reviews);

      await openWriteSheet(tester);
      await tester.tap(find.byKey(const Key('star-2')));
      await tapKey(tester, 'review-submit');

      expect(find.text(AppStrings.reviewSaveError), findsOneWidget);
      expect(find.byKey(const Key('review-submit')), findsOneWidget);
    });

    testWidgets('a text the server finds too long is explained', (tester) async {
      final reviews = FakeReviewRepository(
        saveError: const ApiError(
          message: 'The given data was invalid.',
          code: 'VALIDATION_FAILED',
          statusCode: 422,
          fieldErrors: {
            'comment': ['The comment field must not be greater than 500 characters.'],
          },
        ),
      );
      await openDetail(tester, detail: cafeWith(), reviews: reviews);

      await openWriteSheet(tester);
      await tester.tap(find.byKey(const Key('star-2')));
      await tapKey(tester, 'review-submit');

      expect(find.text(AppStrings.reviewCommentTooLong), findsOneWidget);
    });

    testWidgets('a review that unlocks a badge shows a toast of its own and reloads the user', (tester) async {
      final reviews = FakeReviewRepository(newBadges: const [pengulasBadge]);
      final fakes = await openDetail(tester, detail: cafeWith(), reviews: reviews);
      final userLoads = fakes.auth.meCalls;

      await openWriteSheet(tester);
      await tester.tap(find.byKey(const Key('star-5')));
      await tapKey(tester, 'review-submit');

      // The saved message and the badge are two separate notices.
      expect(find.text(AppStrings.reviewSaved), findsOneWidget);
      expect(find.byKey(const Key('badge-toast-reviewer')), findsOneWidget);
      expect(find.text(AppStrings.newBadge('Pengulas')), findsOneWidget);
      expect(fakes.auth.meCalls, greaterThan(userLoads));

      // The toast goes away by itself after about three seconds.
      await tester.pump(badgeToastDuration);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('badge-toast-reviewer')), findsNothing);
    });
  });

  group('editing and deleting a review', () {
    final mine = makeReview(9, username: 'test_user', rating: 4, comment: 'Mantap', isMine: true);

    Future<Fakes> openOwn(WidgetTester tester) {
      return openDetail(
        tester,
        detail: cafeWith(ratings: 1, rating: 4, mine: mine),
        reviews: FakeReviewRepository(
          pages: [
            reviewPage([mine]),
          ],
        ),
      );
    }

    testWidgets('the form opens with the current stars and text', (tester) async {
      await openOwn(tester);

      await tapKey(tester, 'edit-review');

      expect(find.text(AppStrings.editReview), findsOneWidget);
      expect(find.text(AppStrings.ratingLabel(4)), findsOneWidget);
      final field = tester.widget<TextField>(find.byKey(const Key('review-comment')));
      expect(field.controller?.text, 'Mantap');
      expect(find.byKey(const Key('review-delete')), findsOneWidget);
    });

    testWidgets('saving sends the change to the same review', (tester) async {
      final fakes = await openOwn(tester);

      await tapKey(tester, 'edit-review');
      await tester.tap(find.byKey(const Key('star-2')));
      await tester.pumpAndSettle();
      await tapKey(tester, 'review-submit');

      expect(fakes.reviews.updated, [
        {'id': 9, 'rating': 2, 'comment': 'Mantap'},
      ]);
      expect(fakes.reviews.created, isEmpty);
      expect(find.text(AppStrings.reviewUpdated), findsOneWidget);
    });

    testWidgets('deleting asks for a confirmation first', (tester) async {
      final fakes = await openOwn(tester);

      await tapKey(tester, 'edit-review');
      await tapKey(tester, 'review-delete');

      expect(find.text(AppStrings.deleteReviewBody), findsOneWidget);
      expect(fakes.reviews.deleted, isEmpty);

      await tapKey(tester, 'review-delete-confirm');

      expect(fakes.reviews.deleted, [9]);
      expect(find.byKey(const Key('review-sheet')), findsNothing);
      expect(find.text(AppStrings.reviewDeleted), findsOneWidget);
    });

    testWidgets('backing out of the confirmation keeps the review', (tester) async {
      final fakes = await openOwn(tester);

      await tapKey(tester, 'edit-review');
      await tapKey(tester, 'review-delete');
      await tapKey(tester, 'review-delete-cancel');

      expect(find.text(AppStrings.deleteReviewBody), findsNothing);
      expect(find.byKey(const Key('review-submit')), findsOneWidget);
      expect(fakes.reviews.deleted, isEmpty);
    });
  });

  group('the review prompt after a check-in', () {
    Future<Fakes> checkInAt(WidgetTester tester, CafeDetail detail) async {
      final fakes = await openDetail(
        tester,
        detail: detail,
        checkIns: FakeCheckInRepository(),
      );

      await tapKey(tester, 'check-in');

      return fakes;
    }

    testWidgets('invites a review with five stars', (tester) async {
      await checkInAt(tester, cafeWith());

      expect(find.byKey(const Key('review-prompt')), findsOneWidget);
      expect(find.text(AppStrings.reviewPromptTitle('Kopi Detail')), findsOneWidget);
    });

    testWidgets('tapping a star opens the form with that rating', (tester) async {
      final fakes = await checkInAt(tester, cafeWith());

      await tapKey(tester, 'prompt-star-5');

      expect(find.byKey(const Key('review-sheet')), findsOneWidget);
      expect(find.text(AppStrings.ratingLabel(5)), findsOneWidget);

      await tapKey(tester, 'review-submit');

      expect(fakes.reviews.created, [
        {'cafeId': 1, 'rating': 5, 'comment': null},
      ]);
      expect(find.text(AppStrings.reviewSaved), findsOneWidget);
    });

    testWidgets('is not shown to someone who already reviewed this place', (tester) async {
      await checkInAt(tester, cafeWith(mine: makeReview(9, isMine: true)));

      expect(find.text(AppStrings.checkInSuccessLabel.toUpperCase()), findsOneWidget);
      expect(find.byKey(const Key('review-prompt')), findsNothing);
    });

    testWidgets('is not shown when the server says the user cannot review', (tester) async {
      await checkInAt(tester, cafeWith(canReview: false));

      expect(find.text(AppStrings.checkInSuccessLabel.toUpperCase()), findsOneWidget);
      expect(find.byKey(const Key('review-prompt')), findsNothing);
    });
  });
}
