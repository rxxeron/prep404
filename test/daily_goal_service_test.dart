import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/services/daily_goal_service.dart';
import 'package:prep404/core/services/study_reminder_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DailyGoalService goal;
  var now = DateTime(2026, 12, 11, 10);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    goal = DailyGoalService.instance..clock = () => now;
    now = DateTime(2026, 12, 11, 10);
    await goal.init(await SharedPreferences.getInstance());
  });

  test('defaults to 20 min with no goal set', () {
    expect(goal.hasGoal, isFalse);
    expect(goal.goalMinutes, 20);
    expect(goal.minutesToday, 0);
  });

  test('tracks progress and goal completion', () async {
    await goal.setGoal(10);
    await goal.addStudySeconds(5 * 60);
    expect(goal.minutesToday, 5);
    expect(goal.progress, 0.5);
    expect(goal.minutesLeft, 5);
    await goal.addStudySeconds(6 * 60);
    expect(goal.goalMet, isTrue);
    expect(goal.progress, 1.0);
  });

  test('resets minutes on a new day', () async {
    await goal.addStudySeconds(15 * 60);
    now = DateTime(2026, 12, 12, 8);
    expect(goal.minutesToday, 0);
  });

  test('caps one session at 3 hours', () async {
    await goal.addStudySeconds(10 * 3600);
    expect(goal.minutesToday, 180);
  });

  test('reminder next occurrence rolls to tomorrow when past', () {
    final t = const TimeOfDay(hour: 9, minute: 0);
    expect(StudyReminderService.nextOccurrence(t, DateTime(2026, 12, 11, 8)),
        DateTime(2026, 12, 11, 9));
    expect(StudyReminderService.nextOccurrence(t, DateTime(2026, 12, 11, 9)),
        DateTime(2026, 12, 12, 9));
  });
}
