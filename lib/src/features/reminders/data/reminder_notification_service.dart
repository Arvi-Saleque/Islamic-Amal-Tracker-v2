import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/database/app_database.dart';
import 'reminder_repository.dart';

final reminderNotificationServiceProvider =
    Provider<ReminderNotificationService>((ref) {
      return ReminderNotificationService();
    });

class ReminderNotificationService {
  ReminderNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const _channelId = 'amal_tracker_reminders';
  static const _channelName = 'Amal reminders';
  static const _channelDescription = 'Gentle reminders for tracked amals.';

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    tz_data.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    await _plugin.initialize(
      settings: const InitializationSettings(android: androidSettings),
    );

    _initialized = true;
  }

  Future<bool> requestNotificationPermission() async {
    await initialize();

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await androidPlugin?.requestNotificationsPermission();

    return granted ?? true;
  }

  Future<bool> checkNotificationPermission() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      final enabled = await androidPlugin.areNotificationsEnabled();
      return enabled ?? false;
    }
    return true; // Assume true on other platforms for now
  }

  Future<void> scheduleReminder(ReminderRule rule) async {
    await initialize();

    await cancelReminder(rule);
    if (!rule.isEnabled || rule.hour == null || rule.minute == null) {
      return;
    }

    final days = decodeReminderDaysOfWeek(rule.daysOfWeek);
    if (days.isEmpty) {
      await _scheduleDaily(rule);
      return;
    }

    for (final weekday in days) {
      await _scheduleWeekly(rule, weekday);
    }
  }

  Future<void> cancelReminder(ReminderRule rule) async {
    await initialize();

    final baseId = _notificationIdFor(rule.id);
    await _plugin.cancel(id: baseId);
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      await _plugin.cancel(id: baseId + weekday);
    }
  }

  Future<void> _scheduleDaily(ReminderRule rule) {
    return _plugin.zonedSchedule(
      id: _notificationIdFor(rule.id),
      title: 'Amal reminder',
      body: rule.title,
      scheduledDate: _nextTime(rule.hour!, rule.minute!),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: _payloadFor(rule),
    );
  }

  Future<void> _scheduleWeekly(ReminderRule rule, int weekday) {
    return _plugin.zonedSchedule(
      id: _notificationIdFor(rule.id) + weekday,
      title: 'Amal reminder',
      body: rule.title,
      scheduledDate: _nextWeekdayTime(weekday, rule.hour!, rule.minute!),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: _payloadFor(rule),
    );
  }
}

tz.TZDateTime _nextTime(int hour, int minute) {
  final now = tz.TZDateTime.now(tz.local);
  var scheduled = tz.TZDateTime(
    tz.local,
    now.year,
    now.month,
    now.day,
    hour,
    minute,
  );

  if (!scheduled.isAfter(now)) {
    scheduled = scheduled.add(const Duration(days: 1));
  }

  return scheduled;
}

tz.TZDateTime _nextWeekdayTime(int weekday, int hour, int minute) {
  var scheduled = _nextTime(hour, minute);
  while (scheduled.weekday != weekday) {
    scheduled = scheduled.add(const Duration(days: 1));
  }
  return scheduled;
}

int _notificationIdFor(String id) {
  final hash = id.codeUnits.fold<int>(0, (value, unit) {
    return (value * 31 + unit) & 0x3fffffff;
  });

  return hash == 0 ? 1 : hash;
}

String _payloadFor(ReminderRule rule) {
  return 'reminder:${rule.id}:${rule.targetType}:${rule.targetId}';
}
