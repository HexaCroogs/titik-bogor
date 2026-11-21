import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/utils/format.dart';
import 'package:titik_bogor/features/auth/data/app_user.dart';

void main() {
  test('initialsOf uses the first two words', () {
    expect(initialsOf('Muhammad Fauzan'), 'MF');
    expect(initialsOf('Muhammad Fauzan Abdullah'), 'MF');
    expect(initialsOf('fauzan'), 'FA');
    expect(initialsOf('   '), '?');
  });

  test('monthYear uses Indonesian month names', () {
    expect(monthYear(DateTime(2026, 9, 3)), 'Sep 2026');
    expect(monthYear(DateTime(2026, 10, 1)), 'Okt 2026');
    expect(monthYear(DateTime(2026, 8, 1)), 'Agu 2026');
  });

  test('formatThousands uses dots', () {
    expect(formatThousands(0), '0');
    expect(formatThousands(999), '999');
    expect(formatThousands(1000), '1.000');
    expect(formatThousands(1284), '1.284');
    expect(formatThousands(1234567), '1.234.567');
  });

  test('AppUser reads the join date and builds initials', () {
    final user = AppUser.fromJson({
      'id': 1,
      'name': 'Muhammad Fauzan',
      'username': 'fauzan_ngopi',
      'email': 'fauzan@example.com',
      'role': 'user',
      'total_points': 27,
      'total_checkins': 4,
      'created_at': '2026-11-03T10:00:00+00:00',
    });

    expect(user.initials, 'MF');
    expect(user.createdAt?.year, 2026);
  });

  test('formatDistance switches from meters to kilometers', () {
    expect(formatDistance(0), '0 m');
    expect(formatDistance(450), '450 m');
    expect(formatDistance(999), '999 m');
    expect(formatDistance(1260), '1,3 km');
    expect(formatDistance(2300), '2,3 km');
    expect(formatDistance(12040), '12,0 km');
  });

  test('localizeOpeningHours writes the days in Indonesian', () {
    expect(localizeOpeningHours('Mo-Su 08:00-22:00'), 'Setiap hari 08:00-22:00');
    expect(
      localizeOpeningHours('Mo-Fr 08:00-17:00; Sa 09:00-12:00'),
      'Sen-Jum 08:00-17:00; Sab 09:00-12:00',
    );
    expect(
      localizeOpeningHours('Mo-Su 08:00-22:00; PH off'),
      'Setiap hari 08:00-22:00; hari libur tutup',
    );
  });

  test('formatDuration shows minutes, then hours', () {
    expect(formatDuration(20), '< 1 mnt');
    expect(formatDuration(90), '2 mnt');
    expect(formatDuration(604), '10 mnt');
    expect(formatDuration(3600), '1 jam');
    expect(formatDuration(4500), '1 jam 15 mnt');
  });

  test('formatCheckInDay says today, yesterday, or the date', () {
    // 10 November 2026, 10:00 in Jakarta (03:00 UTC).
    final now = DateTime.utc(2026, 11, 10, 3);

    expect(formatCheckInDay('2026-11-10', now: now), 'Hari ini');
    expect(formatCheckInDay('2026-11-09', now: now), 'Kemarin');
    expect(formatCheckInDay('2026-10-29', now: now), '29 Okt');
    expect(formatCheckInDay('2025-12-31', now: now), '31 Des 2025');
  });

  test('formatCheckInDay counts days in Jakarta time, not UTC', () {
    // 00:30 in Jakarta on the 11th is still the 10th in UTC.
    final now = DateTime.utc(2026, 11, 10, 17, 30);

    expect(formatCheckInDay('2026-11-11', now: now), 'Hari ini');
    expect(formatCheckInDay('2026-11-10', now: now), 'Kemarin');
  });
}
