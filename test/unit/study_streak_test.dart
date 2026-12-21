import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/study_streak.dart';

Map<String, dynamic> _streak(List<String> days,
        {required int current, int freezes = 0, required DateTime now}) =>
    streakFromProgress({
      'streak': {
        'current': current,
        'longest': 4,
        'freezes': freezes,
        'lastActiveDay': '${days.first}T00:00:00.000Z',
      },
      'totals': {'answered': 12},
    }, [
      for (final d in days) {'day': d, 'questions': 3},
    ], now: now);

void main() {
  final monday = DateTime(2026, 12, 21, 15);

  test('a streak over the weekend keeps its Sunday', () {
    final s = _streak(['2026-12-21', '2026-12-20'], current: 2, now: monday);
    expect(s['currentStreak'], 2);
    expect(s['activeDays'], [DateTime(2026, 12, 20), DateTime(2026, 12, 21)]);
    expect(s['weeklyDaysActive'],
        [true, false, false, false, false, false, false]);
    expect((s['timeline'] as List).single['daysCount'], 2);
    expect((s['timeline'] as List).single['isActive'], isTrue);
    expect((s['highestStreak'], s['totalQuestionsSolved']), (4, 12));
  });

  test('a gap starts a new run', () {
    final s = _streak(['2026-12-21', '2026-12-17', '2026-12-16'],
        current: 1, now: monday);
    expect((s['totalStreakCycles'], s['lowestStreak'], s['totalActiveDays']),
        (2, 2, 3));
  });

  test('a day with only a battle or card reviews is not a study day', () {
    final s = streakFromProgress({
      'streak': {'current': 1, 'lastActiveDay': '2026-12-21'},
    }, [
      {'day': '2026-12-21', 'questions': 3},
      {'day': '2026-12-20', 'questions': 0, 'xp': 30},
    ], now: monday);
    expect(s['activeDays'], [DateTime(2026, 12, 21)]);
  });

  test('a run still going is not the lowest completed one', () {
    final s = _streak(['2026-12-21', '2026-12-20'], current: 2, now: monday);
    expect(s['lowestStreak'], 0);
  });

  test('a freeze carries the current run over one missed day', () {
    final s =
        _streak(['2026-12-21', '2026-12-19'], current: 2, now: monday);
    final run = (s['timeline'] as List).single;
    expect((run['daysCount'], run['usedFreeze']), (2, true));
  });

  test('a streak nobody kept is over, whatever the last count was', () {
    final s = _streak(['2026-12-15', '2026-12-14'], current: 2, now: monday);
    expect(s['currentStreak'], 0);
    expect((s['timeline'] as List).first['isActive'], isFalse);
  });
}
