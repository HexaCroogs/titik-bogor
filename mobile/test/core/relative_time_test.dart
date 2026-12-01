import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/utils/relative_time.dart';

void main() {
  final now = DateTime.utc(2026, 11, 29, 12);

  String ago(Duration duration) => relativeTime(now.subtract(duration), now: now);

  test('under a minute is "Baru saja"', () {
    expect(ago(const Duration(seconds: 20)), 'Baru saja');
    expect(ago(Duration.zero), 'Baru saja');
  });

  test('a moment in the future is also "Baru saja"', () {
    expect(relativeTime(now.add(const Duration(minutes: 3)), now: now), 'Baru saja');
  });

  test('minutes', () {
    expect(ago(const Duration(minutes: 1)), '1 mnt lalu');
    expect(ago(const Duration(minutes: 59)), '59 mnt lalu');
  });

  test('hours', () {
    expect(ago(const Duration(minutes: 60)), '1 jam lalu');
    expect(ago(const Duration(hours: 23, minutes: 59)), '23 jam lalu');
  });

  test('yesterday, then days', () {
    expect(ago(const Duration(hours: 24)), 'Kemarin');
    expect(ago(const Duration(hours: 47)), 'Kemarin');
    expect(ago(const Duration(days: 2)), '2 hari lalu');
    expect(ago(const Duration(days: 6)), '6 hari lalu');
  });

  test('after a week it is the date, in Jakarta time', () {
    expect(ago(const Duration(days: 7)), '22 Nov 2026');
    expect(ago(const Duration(days: 40)), '20 Okt 2026');
  });
}
