import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// One local notification per day at the student's chosen study time.
/// Inexact scheduling: no exact-alarm permission, a few minutes of drift is fine.
class StudyReminderService {
  StudyReminderService._();
  static final StudyReminderService instance = StudyReminderService._();

  static const int _id = 4040;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _ensureReady() async {
    if (_ready || !_supported) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  /// Next occurrence of [time] strictly after [now].
  static DateTime nextOccurrence(TimeOfDay time, DateTime now) {
    var at = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    return at;
  }

  Future<void> scheduleDaily(TimeOfDay time, int goalMinutes) async {
    if (!_supported) return;
    try {
      await _ensureReady();
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      final now = tz.TZDateTime.now(tz.local);
      final next = nextOccurrence(time, now);
      await _plugin.zonedSchedule(
        id: _id,
        title: 'Study time 📚',
        body: 'Your $goalMinutes-min goal keeps your streak alive. Start a quick review?',
        scheduledDate: tz.TZDateTime(
            tz.local, next.year, next.month, next.day, next.hour, next.minute),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'study_reminder',
            'Study reminder',
            channelDescription: 'Once-a-day reminder at your study time',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Study reminder scheduling failed: $e');
    }
  }

  Future<void> cancel() async {
    if (!_supported) return;
    try {
      await _ensureReady();
      await _plugin.cancel(id: _id);
    } catch (_) {}
  }
}
