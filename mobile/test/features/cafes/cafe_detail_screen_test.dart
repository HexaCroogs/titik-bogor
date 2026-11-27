import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/core/utils/url_opener.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_models.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/features/reviews/data/review_repository.dart';

import '../../helpers/fakes.dart';
import '../../helpers/review_fakes.dart';

/// Remembers every link the app tried to open.
class UrlRecorder {
  final List<Uri> opened = [];
  bool Function(Uri uri) accept = (_) => true;

  Future<bool> call(Uri uri) async {
    opened.add(uri);
    return accept(uri);
  }
}

CafeDetail detailFor(
  int id, {
  String name = 'Kopi Detail',
  double rating = 0,
  int ratings = 0,
  String? phone,
  String? website,
  String? hours,
}) {
  return CafeDetail(
    id: id,
    name: name,
    category: const CafeCategory(id: 1, name: 'Kafe', slug: 'kafe'),
    address: 'Jalan Raya Pajajaran',
    latitude: -6.5953,
    longitude: 106.7948,
    ratingAvg: rating,
    ratingCount: ratings,
    phone: phone,
    website: website,
    openingHours: hours,
  );
}

Future<void> pumpHome(
  WidgetTester tester, {
  required FakeCafeRepository repo,
  FakeLocationService? location,
  UrlRecorder? urls,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage('stored-token')),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(repo),
        reviewRepositoryProvider.overrideWithValue(FakeReviewRepository()),
        locationServiceProvider.overrideWithValue(
          location ?? FakeLocationService(currentStatus: LocationStatus.denied),
        ),
        urlOpenerProvider.overrideWithValue((urls ?? UrlRecorder()).call),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Taps the list card for [name] and waits for the detail screen.
Future<void> openDetail(WidgetTester tester, String name) async {
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tapping a card opens the detail, and back returns to the list', (tester) async {
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      details: {1: detailFor(1, name: 'Kopi Detail')},
    );

    await pumpHome(tester, repo: repo);
    await openDetail(tester, 'Kopi Satu');

    expect(find.text(AppStrings.detailTitle), findsOneWidget);
    expect(find.text('Kopi Detail'), findsOneWidget);
    expect(find.text('Jalan Raya Pajajaran'), findsOneWidget);
    expect(find.byKey(const Key('nav-0')), findsNothing);

    await tester.tap(find.byKey(const Key('back')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.exploreTitle), findsOneWidget);
    expect(find.byKey(const Key('nav-0')), findsOneWidget);
  });

  testWidgets('a cafe without reviews shows a dash and the no-reviews hint', (tester) async {
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      details: {1: detailFor(1)},
    );

    await pumpHome(tester, repo: repo);
    await openDetail(tester, 'Kopi Satu');

    expect(find.text('\u2013'), findsNWidgets(2)); // rating and distance
    expect(find.text(AppStrings.noReviews), findsOneWidget);
  });

  testWidgets('a rated cafe shows its rating and review count', (tester) async {
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      details: {1: detailFor(1, rating: 4.7, ratings: 331)},
    );

    await pumpHome(tester, repo: repo);
    await openDetail(tester, 'Kopi Satu');

    expect(find.text('4,7'), findsOneWidget);
    expect(find.text(AppStrings.reviewCount(331)), findsOneWidget);
  });

  testWidgets('the distance shows once the location is known', (tester) async {
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      details: {1: detailFor(1)},
    );

    await pumpHome(tester, repo: repo, location: FakeLocationService());
    await openDetail(tester, 'Kopi Satu');

    expect(find.text('75 m'), findsOneWidget);
  });

  testWidgets('opening hours are shown in Indonesian', (tester) async {
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      details: {1: detailFor(1, hours: 'Mo-Su 08:00-22:00')},
    );

    await pumpHome(tester, repo: repo);
    await openDetail(tester, 'Kopi Satu');

    expect(find.text('${AppStrings.openingHours}: Setiap hari 08:00-22:00'), findsOneWidget);
  });

  testWidgets('"Buka di Google Maps" opens Google Maps with the cafe as the destination',
      (tester) async {
    final urls = UrlRecorder();
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      details: {1: detailFor(1, name: 'Kopi Detail')},
    );

    await pumpHome(tester, repo: repo, urls: urls);
    await openDetail(tester, 'Kopi Satu');

    await tester.tap(find.byKey(const Key('google-maps')));
    await tester.pumpAndSettle();

    final opened = urls.opened.single;
    expect(opened.host, 'www.google.com');
    expect(opened.path, '/maps/dir/');
    expect(opened.queryParameters['api'], '1');
    expect(opened.queryParameters['destination'], '-6.5953,106.7948');
  });

  testWidgets('a message appears when Google Maps cannot be opened', (tester) async {
    final urls = UrlRecorder()..accept = (_) => false;
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      details: {1: detailFor(1)},
    );

    await pumpHome(tester, repo: repo, urls: urls);
    await openDetail(tester, 'Kopi Satu');

    await tester.tap(find.byKey(const Key('google-maps')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.cannotOpen), findsOneWidget);
  });

  testWidgets('call and website buttons only appear when the cafe has them', (tester) async {
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      details: {1: detailFor(1)},
    );

    await pumpHome(tester, repo: repo);
    await openDetail(tester, 'Kopi Satu');

    expect(find.byKey(const Key('call')), findsNothing);
    expect(find.byKey(const Key('website')), findsNothing);
  });

  testWidgets('the call and website buttons open the right links', (tester) async {
    final urls = UrlRecorder();
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      details: {1: detailFor(1, phone: '+6281234567890', website: 'https://example.com')},
    );

    await pumpHome(tester, repo: repo, urls: urls);
    await openDetail(tester, 'Kopi Satu');

    await tester.tap(find.byKey(const Key('call')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('website')));
    await tester.pumpAndSettle();

    expect(urls.opened[0].toString(), 'tel:+6281234567890');
    expect(urls.opened[1].toString(), 'https://example.com');
  });

  testWidgets('a cafe that no longer exists shows a friendly message', (tester) async {
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      detailError: const ApiError(
        message: 'Resource not found.',
        code: 'NOT_FOUND',
        statusCode: 404,
      ),
    );

    await pumpHome(tester, repo: repo);
    await openDetail(tester, 'Kopi Satu');

    expect(find.text(AppStrings.emptyTitle), findsOneWidget);
  });

  testWidgets('the bottom navigation switches between the tabs', (tester) async {
    await pumpHome(tester, repo: FakeCafeRepository());
    expect(find.text(AppStrings.exploreTitle), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-3')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profile-header')), findsOneWidget);
    expect(find.byKey(const Key('back')), findsNothing);

    await tester.tap(find.byKey(const Key('nav-0')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.exploreTitle), findsOneWidget);
  });
}
