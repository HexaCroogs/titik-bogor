import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/config/release_check.dart';

const _goodApi = 'https://api.example.com/api/v1';
const _goodTiles = 'https://maps.example.com/tile/{z}/{x}/{y}.png?apiKey=KEY';
const _goodCredit = 'Powered by Example Maps | \u00A9 OpenStreetMap contributors';
const _goodEmail = 'halo@example.com';

List<String> _check({
  String api = _goodApi,
  String tiles = _goodTiles,
  String credit = _goodCredit,
  String email = _goodEmail,
}) {
  return ReleaseCheck.problems(
    apiBaseUrl: api,
    tileUrlTemplate: tiles,
    tileAttribution: credit,
    contactEmail: email,
  );
}

void main() {
  group('ReleaseCheck.problems', () {
    test('a release-ready setup has no problems', () {
      expect(_check(), isEmpty);
    });

    test('an http API address is refused', () {
      expect(_check(api: 'http://10.0.2.2:8000/api/v1'), contains(startsWith('API_BASE_URL')));
    });

    test('an empty API address is refused', () {
      expect(_check(api: ''), contains(startsWith('API_BASE_URL')));
    });

    test('the public OpenStreetMap tile server is refused', () {
      final found = _check(tiles: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');

      expect(found, contains(startsWith('TILE_URL_TEMPLATE')));
    });

    test('a tile address without the placeholders is refused', () {
      expect(_check(tiles: 'https://maps.example.com/tile.png'), contains(startsWith('TILE_URL_TEMPLATE')));
    });

    test('a plain http tile address is refused', () {
      expect(_check(tiles: 'http://maps.example.com/{z}/{x}/{y}.png'), contains(startsWith('TILE_URL_TEMPLATE')));
    });

    test('the OpenStreetMap credit alone is not enough for another provider', () {
      expect(_check(credit: '\u00A9 OpenStreetMap contributors'), contains(startsWith('TILE_ATTRIBUTION')));
    });

    test('a missing contact email is refused', () {
      expect(_check(email: ''), contains(startsWith('CONTACT_EMAIL')));
    });

    test('every problem is reported, not only the first', () {
      expect(_check(api: 'http://x', email: ''), hasLength(2));
    });
  });

  test('currentProblems stays empty outside a release build', () {
    expect(ReleaseCheck.currentProblems(), isEmpty);
  });

  testWidgets('the problem screen lists what to fix', (tester) async {
    await tester.pumpWidget(
      const ConfigProblemApp(problems: ['API_BASE_URL must start with https://']),
    );

    expect(find.text('This build is not ready for release'), findsOneWidget);
    expect(find.textContaining('API_BASE_URL'), findsOneWidget);
  });
}
