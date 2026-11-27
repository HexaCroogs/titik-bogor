import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/features/gamification/data/gamification_models.dart';

BadgeInfo badge(String code, {DateTime? earnedAt, bool? earned}) {
  return BadgeInfo(
    id: code.length,
    code: code,
    name: code,
    description: code,
    icon: 'x',
    earned: earned ?? earnedAt != null,
    earnedAt: earnedAt,
  );
}

List<String> codes(List<BadgeInfo> badges) => [for (final item in badges) item.code];

void main() {
  group('sortBadgesForDisplay', () {
    test('earned badges come first, then the locked ones in the server order', () {
      final sorted = sortBadgesForDisplay([
        badge('a_locked'),
        badge('b_earned', earnedAt: DateTime.utc(2026, 11, 1)),
        badge('c_locked'),
        badge('d_earned', earnedAt: DateTime.utc(2026, 11, 2)),
      ]);

      expect(codes(sorted), ['d_earned', 'b_earned', 'a_locked', 'c_locked']);
    });

    test('a badge that was just unlocked moves from the bottom to the top', () {
      // "reviewer" is last in the server order, as in the real list.
      final sorted = sortBadgesForDisplay([
        badge('first_checkin', earnedAt: DateTime.utc(2026, 11, 10)),
        badge('coffee_lover'),
        badge('top_10'),
        badge('reviewer', earnedAt: DateTime.utc(2026, 11, 26)),
      ]);

      expect(codes(sorted), ['reviewer', 'first_checkin', 'coffee_lover', 'top_10']);
    });

    test('earned at the same moment keeps the server order', () {
      final moment = DateTime.utc(2026, 11, 10, 3);
      final sorted = sortBadgesForDisplay([
        badge('one', earnedAt: moment),
        badge('two', earnedAt: moment),
        badge('three', earnedAt: moment),
      ]);

      expect(codes(sorted), ['one', 'two', 'three']);
    });

    test('an earned badge without a date counts as the oldest earned one', () {
      final sorted = sortBadgesForDisplay([
        badge('undated', earned: true),
        badge('dated', earnedAt: DateTime.utc(2026, 11, 10)),
      ]);

      expect(codes(sorted), ['dated', 'undated']);
    });

    test('sorting twice gives the same order, and the input is left alone', () {
      final input = [
        badge('locked'),
        badge('earned', earnedAt: DateTime.utc(2026, 11, 10)),
      ];

      final once = sortBadgesForDisplay(input);
      final twice = sortBadgesForDisplay(once);

      expect(codes(input), ['locked', 'earned']);
      expect(codes(once), codes(twice));
    });

    test('an empty list stays empty', () {
      expect(sortBadgesForDisplay(const []), isEmpty);
    });
  });
}
