import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:shared_preferences/shared_preferences.dart';

import 'study_reminder_service.dart';

/// Daily study goal: the minutes the student committed to, how much they
/// studied today, and the time they want a reminder. Stored on device.
class DailyGoalService extends ChangeNotifier {
  DailyGoalService._();
  static final DailyGoalService instance = DailyGoalService._();

  static const goalOptions = [10, 20, 40, 60];
  static const _kGoal = 'daily_goal_minutes';
  static const _kDay = 'daily_goal_day';
  static const _kSeconds = 'daily_goal_seconds_today';
  static const _kReminder = 'daily_goal_reminder_minutes';

  SharedPreferences? _prefs;
  DateTime Function() clock = DateTime.now;

  int? _goalMinutes;
  int _secondsToday = 0;
  String _day = '';
  int? _reminderMinutesOfDay;

  Future<void> init([SharedPreferences? prefs]) async {
    if (_prefs != null && prefs == null) return;
    _prefs = prefs ?? await SharedPreferences.getInstance();
    _goalMinutes = _prefs!.getInt(_kGoal);
    _reminderMinutesOfDay = _prefs!.getInt(_kReminder);
    _day = _prefs!.getString(_kDay) ?? '';
    _secondsToday = _prefs!.getInt(_kSeconds) ?? 0;
    _rollDay();
    notifyListeners();
  }

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _rollDay() {
    final today = dayKey(clock());
    if (_day != today) {
      _day = today;
      _secondsToday = 0;
      _prefs?.setString(_kDay, _day);
      _prefs?.setInt(_kSeconds, 0);
    }
  }

  bool get hasGoal => _goalMinutes != null;
  int get goalMinutes => _goalMinutes ?? 20;

  int get minutesToday {
    _rollDay();
    return _secondsToday ~/ 60;
  }

  /// 0..1 progress toward today's goal.
  double get progress => (minutesToday / goalMinutes).clamp(0.0, 1.0);
  bool get goalMet => minutesToday >= goalMinutes;
  int get minutesLeft => (goalMinutes - minutesToday).clamp(0, goalMinutes);

  TimeOfDay? get reminderTime => _reminderMinutesOfDay == null
      ? null
      : TimeOfDay(
          hour: _reminderMinutesOfDay! ~/ 60,
          minute: _reminderMinutesOfDay! % 60,
        );

  Future<void> setGoal(int minutes) async {
    _goalMinutes = minutes;
    await _prefs?.setInt(_kGoal, minutes);
    notifyListeners();
  }

  /// Saves the reminder time (null turns it off) and reschedules it.
  Future<void> setReminder(TimeOfDay? time) async {
    if (time == null) {
      _reminderMinutesOfDay = null;
      await _prefs?.remove(_kReminder);
      await StudyReminderService.instance.cancel();
    } else {
      _reminderMinutesOfDay = time.hour * 60 + time.minute;
      await _prefs?.setInt(_kReminder, _reminderMinutesOfDay!);
      await StudyReminderService.instance.scheduleDaily(time, goalMinutes);
    }
    notifyListeners();
  }

  /// Adds study time from an exam, review session, or practice.
  Future<void> addStudySeconds(int seconds) async {
    if (seconds <= 0) return;
    _rollDay();
    // Cap a single session at 3h so a left-open screen can't inflate the day.
    _secondsToday += seconds.clamp(0, 3 * 3600);
    await _prefs?.setInt(_kSeconds, _secondsToday);
    notifyListeners();
  }
}
