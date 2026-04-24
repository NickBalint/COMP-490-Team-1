import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/models.dart';

/// Handles scheduling local notifications for workout reminders.
///
/// Uses flutter_local_notifications to schedule a daily 9 AM notification
/// for each day the user has a scheduled workout. Notifications are
/// scheduled on the device itself — no server needed.
class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _reminderHour = 9; // 9 AM local time
  static const int _reminderMinute = 0;
  static const String _channelId = 'workout_reminders';
  static const String _channelName = 'Workout Reminders';
  static const String _channelDescription =
      'Daily reminders for your scheduled workouts';

  bool _initialized = false;

  /// Initialize the notification plugin and timezone database.
  /// Safe to call multiple times.
  Future<void> init() async {
    if (_initialized) return;

    // Initialize timezone database so we can schedule in the device's local time
    tz.initializeTimeZones();
    try {
      final localTimeZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTimeZone.identifier));
    } catch (e) {
      debugPrint('Failed to set local timezone: $e');
      // Falls back to UTC — notifications still work but timing may be off
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    _initialized = true;
  }

  /// Request permission to show notifications.
  /// Returns true if granted, false otherwise.
  Future<bool> requestPermissions() async {
    await init();

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }

    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      final granted = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return false;
  }

  /// Cancel all scheduled workout reminders.
  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }

  /// Schedule workout reminders for every workout day in the user's plan.
  /// Fires at 9 AM local time on each day that has a scheduled workout.
  /// Skips rest days.
  Future<void> scheduleWorkoutReminders(WorkoutPlan? plan) async {
    await init();
    await cancelAll();

    if (plan == null) return;

    const dayNameToWeekday = {
      'Sunday': DateTime.sunday,
      'Monday': DateTime.monday,
      'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday,
      'Thursday': DateTime.thursday,
      'Friday': DateTime.friday,
      'Saturday': DateTime.saturday,
    };

    int notificationId = 0;
    for (final workout in plan.workouts) {
      final dayName = workout.dayOfWeek;
      if (dayName == null) continue;

      final weekday = dayNameToWeekday[dayName];
      if (weekday == null) continue;

      final scheduledTime = _nextInstanceOfWeekday(weekday);

      try {
        await _plugin.zonedSchedule(
          id: notificationId++,
          title: 'Time to work out!',
          body:
              'Today is ${workout.name} ${workout.imageIcon} — don\'t forget your ${workout.durationMinutes} min session.',
          scheduledDate: scheduledTime,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              channelDescription: _channelDescription,
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      } catch (e) {
        debugPrint('Failed to schedule notification for $dayName: $e');
      }
    }
  }

  /// Returns the next instance of the given weekday at _reminderHour in the
  /// device's local timezone. If today is that weekday and the reminder time
  /// has already passed, returns next week.
  tz.TZDateTime _nextInstanceOfWeekday(int weekday) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      _reminderHour,
      _reminderMinute,
    );

    // Advance to the target weekday
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    // If target is today but the time already passed, schedule for next week
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 7));
    }

    return scheduled;
  }
}
