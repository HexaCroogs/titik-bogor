import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/features/gamification/data/gamification_repository.dart';

import '../../helpers/fake_http_adapter.dart';

GamificationRepository repositoryFor(FakeHttpAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'))..httpClientAdapter = adapter;

  return GamificationRepository(dio);
}

void main() {
  test('the leaderboard is parsed, with my own position', () async {
    final adapter = FakeHttpAdapter({
      'data': [
        {
          'rank': 1,
          'user': {'id': 3, 'username': 'fauzan_ngopi'},
          'total_points': 120,
          'total_checkins': 12,
          'is_me': false,
        },
        {
          'rank': 2,
          'user': {'id': 4, 'username': 'ayu'},
          'total_points': 90,
          'total_checkins': 9,
          'is_me': true,
        },
      ],
      'meta': {
        'me': {'rank': 57, 'total_points': 20, 'total_checkins': 2},
        'total': 240,
        'size': 50,
      },
    });

    final board = await repositoryFor(adapter).leaderboard();

    expect(adapter.lastRequest!.path, '/leaderboard');
    expect(board.entries.length, 2);
    expect(board.entries.first.username, 'fauzan_ngopi');
    expect(board.entries.last.isMe, isTrue);
    expect(board.me?.rank, 57);
    expect(board.total, 240);
    expect(board.size, 50);
  });

  test('a user without points has no position', () async {
    final adapter = FakeHttpAdapter({
      'data': <Object>[],
      'meta': {'me': null, 'total': 0, 'size': 50},
    });

    final board = await repositoryFor(adapter).leaderboard();

    expect(board.me, isNull);
    expect(board.entries, isEmpty);
  });

  test('the badges are parsed with their progress and earned date', () async {
    final adapter = FakeHttpAdapter({
      'data': [
        {
          'id': 1,
          'code': 'first_checkin',
          'name': 'Check-in Pertama',
          'description': '1 check-in',
          'icon': '\u2615',
          'earned': true,
          'earned_at': '2026-11-10T03:00:00+00:00',
          'progress': {'current': 1, 'target': 1},
        },
        {
          'id': 2,
          'code': 'coffee_lover',
          'name': 'Penikmat Kopi',
          'description': '5 check-in',
          'icon': '\u{1F525}',
          'earned': false,
          'earned_at': null,
          'progress': {'current': 3, 'target': 5},
        },
        {
          'id': 6,
          'code': 'top_10',
          'name': 'Top 10',
          'description': 'Masuk 10 besar',
          'icon': '\u{1F451}',
          'earned': false,
          'earned_at': null,
          'progress': null,
        },
      ],
      'meta': {'earned': 1, 'total': 3},
    });

    final collection = await repositoryFor(adapter).badges();

    expect(adapter.lastRequest!.path, '/badges');
    expect(collection.earned, 1);
    expect(collection.total, 3);

    final first = collection.badges[0];
    expect(first.earned, isTrue);
    expect(first.earnedAt?.toUtc().year, 2026);

    final second = collection.badges[1];
    expect(second.earned, isFalse);
    expect(second.earnedAt, isNull);
    expect(second.progress?.current, 3);
    expect(second.progress?.ratio, closeTo(0.6, 0.0001));

    expect(collection.badges[2].progress, isNull);
  });

  test('progress never goes past the target', () async {
    final adapter = FakeHttpAdapter({
      'data': [
        {
          'id': 1,
          'code': 'a',
          'name': 'A',
          'description': 'a',
          'icon': 'x',
          'earned': true,
          'earned_at': '2026-11-10T03:00:00+00:00',
          'progress': {'current': 9, 'target': 5},
        },
      ],
      'meta': {'earned': 1, 'total': 1},
    });

    final collection = await repositoryFor(adapter).badges();

    expect(collection.badges.single.progress?.ratio, 1.0);
  });
}
