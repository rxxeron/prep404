/// Works out the streak screens' numbers from `/api/v2/me/progress` and the
/// learner's study days (`/api/v2/me/progress/days`).
library;

DateTime _date(DateTime d) => DateTime(d.year, d.month, d.day);

/// "2026-12-20" or a full timestamp, as a plain date.
DateTime? parseStudyDay(dynamic raw) {
  final text = raw?.toString() ?? '';
  return text.length < 10 ? null : DateTime.tryParse(text.substring(0, 10));
}

int _gap(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day)
    .difference(DateTime.utc(a.year, a.month, a.day))
    .inDays;

/// [days] are rows of `{day, questions}`. Runs are read from those days; the
/// current streak is always the server's own number, because it also knows
/// about streak freezes.
Map<String, dynamic> streakFromProgress(
    Map<String, dynamic> progress, List<Map> days,
    {DateTime? now}) {
  final streak = progress['streak'] is Map
      ? Map<String, dynamic>.from(progress['streak'] as Map)
      : <String, dynamic>{};
  int read(Map m, String a, String b) =>
      ((m[a] ?? m[b]) as num?)?.toInt() ?? 0;

  final today = _date(now ?? DateTime.now());
  final lastActive = parseStudyDay(streak['lastActiveDay']);
  // A battle or a card review also makes a row for its day, without questions;
  // those do not count towards the streak.
  final questions = <DateTime, int>{
    for (final d in days)
      if (parseStudyDay(d['day']) case final day?)
        if (((d['questions'] as num?)?.toInt() ?? 0) case final n
            when n > 0 || day == lastActive)
          day: n,
  };
  final sorted = questions.keys.toList()..sort();

  // The server clears a broken streak only at the next study day.
  final last = lastActive ?? (sorted.isEmpty ? null : sorted.last);
  final freezes = read(streak, 'freezes', 'streakFreezesAvailable');
  final alive =
      last != null && _gap(last, today) <= (freezes > 0 ? 2 : 1);
  final current =
      alive || last == null ? read(streak, 'current', 'currentStreak') : 0;

  final runs = <List<DateTime>>[];
  for (final day in sorted.reversed) {
    final run = runs.isEmpty ? null : runs.last;
    final gap = run == null ? 0 : _gap(day, run.first);
    // Only the current run is known to have been carried over a missed day.
    final frozen = runs.length == 1 && gap == 2 && run!.length < current;
    if (run != null && (gap == 1 || frozen)) {
      run.insert(0, day);
    } else {
      runs.add([day]);
    }
  }

  final monday = DateTime(today.year, today.month, today.day - today.weekday + 1);
  // The run still going is not a completed one.
  final completed = [
    for (final run in runs.skip(alive ? 1 : 0)) run.length,
  ]..sort();
  return {
    ...streak,
    'current': current,
    'currentStreak': current,
    'longest': read(streak, 'longest', 'longestStreak'),
    'longestStreak': read(streak, 'longest', 'longestStreak'),
    'highestStreak': read(streak, 'longest', 'longestStreak'),
    'lowestStreak': completed.isEmpty ? 0 : completed.first,
    'totalActiveDays': sorted.length,
    'totalStreakCycles': runs.length,
    'streakFreezesAvailable': freezes,
    'totalQuestionsSolved':
        ((progress['totals'] as Map?)?['answered'] as num?)?.toInt() ?? 0,
    'activeDays': sorted,
    'weeklyDaysActive': [
      for (var i = 0; i < 7; i++)
        questions.containsKey(
            DateTime(monday.year, monday.month, monday.day + i)),
    ],
    'timeline': [
      for (final (i, run) in runs.indexed)
        {
          'startDate': run.first.toIso8601String(),
          'endDate': run.last.toIso8601String(),
          'daysCount': run.length,
          'questionsSolved':
              run.fold<int>(0, (sum, d) => sum + questions[d]!),
          'isActive': i == 0 && alive,
          'usedFreeze': _gap(run.first, run.last) >= run.length,
        },
    ],
  };
}
