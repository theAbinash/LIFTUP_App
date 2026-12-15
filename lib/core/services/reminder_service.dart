import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const int _workoutBaseId = 1000;
  static const int _weightBaseId = 2000;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await _ensureInitialized();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final androidGranted = await android?.requestNotificationsPermission();

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final iosGranted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    if (androidGranted == false || iosGranted == false) {
      return false;
    }
    return true;
  }

  Future<void> syncReminders({
    required bool masterEnabled,
    required bool workoutEnabled,
    required List<int> workoutWeekdays,
    required TimeOfDay workoutTime,
    required bool weightEnabled,
    required List<int> weightWeekdays,
    required TimeOfDay weightTime,
  }) async {
    await _ensureInitialized();

    // Cancel existing weekly slots first to prevent duplicates
    for (int d = 1; d <= 7; d++) {
      await _plugin.cancel(_workoutBaseId + d);
      await _plugin.cancel(_weightBaseId + d);
    }

    if (!masterEnabled) return;

    if (workoutEnabled && workoutWeekdays.isNotEmpty) {
      for (final day in workoutWeekdays) {
        if (day < 1 || day > 7) continue;
        await _scheduleWeekly(
          id: _workoutBaseId + day,
          weekday: day,
          time: workoutTime,
          title: 'Time to train',
          body: 'Your LiftUp workout is waiting. Let’s build momentum.',
          channelId: 'liftup_workout_reminders',
          channelName: 'Workout Reminders',
        );
      }
    }

    if (weightEnabled && weightWeekdays.isNotEmpty) {
      for (final day in weightWeekdays) {
        if (day < 1 || day > 7) continue;
        await _scheduleWeekly(
          id: _weightBaseId + day,
          weekday: day,
          time: weightTime,
          title: 'Weigh-In Reminder',
          body: 'Log your morning weight in LiftUp to keep your trend accurate.',
          channelId: 'liftup_weight_reminders',
          channelName: 'Weigh-In Reminders',
        );
      }
    }
  }

  Future<void> _scheduleWeekly({
    required int id,
    required int weekday,
    required TimeOfDay time,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
  }) async {
    final next = _nextInstanceOfWeekdayAndTime(weekday, time);
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      next,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  tz.TZDateTime _nextInstanceOfWeekdayAndTime(int weekday, TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    while (scheduled.weekday != weekday || scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
