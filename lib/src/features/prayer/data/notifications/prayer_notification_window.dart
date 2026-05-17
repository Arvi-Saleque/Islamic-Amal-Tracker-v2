part of 'prayer_notification_scheduler.dart';

const _kWindowDays = 7;

Future<void> _scheduleWindow(
  PrayerNotificationScheduler scheduler, {
  required PrayerTimeSettings settings,
  required DateTime from,
  required List<ReminderRule> prayerRelativeRules,
}) async {
  for (var i = 0; i < _kWindowDays; i++) {
    final date = from.add(Duration(days: i));
    try {
      final times = await scheduler._service.fetchPrayerTimes(
        date: date,
        settings: settings,
      );
      await _scheduleDayDefault(scheduler._plugin, times, date);
      for (final rule in prayerRelativeRules) {
        await _scheduleDayRule(scheduler._plugin, rule, times, date);
      }
    } catch (_) {
      // Best-effort — continue even if one day fails
    }
  }
}

Future<void> _cancelWindow(
  FlutterLocalNotificationsPlugin plugin,
  DateTime windowStart,
  List<ReminderRule> rules,
) async {
  for (var i = 0; i < _kWindowDays; i++) {
    final date = windowStart.add(Duration(days: i));
    final dateStr = prayerNotifDateStr(date);
    for (final prayer in _defaultPrayerOffsets.keys) {
      await plugin.cancel(id: _defaultPrayerNotificationId(prayer, dateStr));
    }
    await plugin.cancel(id: _dhikrNotificationId('morning', dateStr));
    await plugin.cancel(id: _dhikrNotificationId('evening', dateStr));
    for (final rule in rules) {
      await plugin.cancel(
        id: prayerRelativeRuleNotificationId(rule.id, dateStr),
      );
    }
  }
}

Future<void> _scheduleDayDefault(
  FlutterLocalNotificationsPlugin plugin,
  DailyPrayerTimes times,
  DateTime date,
) async {
  final dateStr = prayerNotifDateStr(date);
  final now = tz.TZDateTime.now(tz.local);

  for (final entry in _defaultPrayerOffsets.entries) {
    final prayer = entry.key;
    final offsetMin = entry.value;
    final prayerTime = _prayerTimeForName(prayer, times)!;
    final notifyTime = _tzDateTimeForDay(
      date,
      prayerTime.hour,
      prayerTime.minute,
      offsetMinutes: offsetMin,
    );
    if (!notifyTime.isAfter(now)) continue;

    final label = prayerLabel(prayer);
    await plugin.zonedSchedule(
      id: _defaultPrayerNotificationId(prayer, dateStr),
      title: label,
      body: offsetMin > 0 ? '$offsetMin min since $label' : '$label time',
      scheduledDate: notifyTime,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _prayerChannelId,
          _prayerChannelName,
          channelDescription: _prayerChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'prayer:$prayer:$dateStr',
    );
  }

  // Morning dhikr (Fajr + 30 min)
  final morningTime = _tzDateTimeForDay(
    date,
    times.fajr.hour,
    times.fajr.minute,
    offsetMinutes: 30,
  );
  if (morningTime.isAfter(now)) {
    await plugin.zonedSchedule(
      id: _dhikrNotificationId('morning', dateStr),
      title: 'Morning dhikr',
      body: 'Time for your morning azkar',
      scheduledDate: morningTime,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _dhikrChannelId,
          _dhikrChannelName,
          channelDescription: _dhikrChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'dhikr:morning:$dateStr',
    );
  }

  // Evening dhikr (Maghrib + 30 min)
  final eveningTime = _tzDateTimeForDay(
    date,
    times.maghrib.hour,
    times.maghrib.minute,
    offsetMinutes: 30,
  );
  if (eveningTime.isAfter(now)) {
    await plugin.zonedSchedule(
      id: _dhikrNotificationId('evening', dateStr),
      title: 'Evening dhikr',
      body: 'Time for your evening azkar',
      scheduledDate: eveningTime,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _dhikrChannelId,
          _dhikrChannelName,
          channelDescription: _dhikrChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'dhikr:evening:$dateStr',
    );
  }
}

Future<void> _scheduleDayRule(
  FlutterLocalNotificationsPlugin plugin,
  ReminderRule rule,
  DailyPrayerTimes times,
  DateTime date,
) async {
  final anchor = rule.anchorPrayer;
  final offset = rule.anchorOffset;
  if (anchor == null || offset == null || !rule.isEnabled) return;

  final prayerTime = _prayerTimeForName(anchor, times);
  if (prayerTime == null) return;

  final scheduleType = ReminderScheduleType.values.firstWhere(
    (t) => t.value == rule.scheduleType,
    orElse: () => ReminderScheduleType.afterPrayer,
  );

  final minutesDelta = scheduleType == ReminderScheduleType.beforePrayer
      ? -offset
      : offset;

  final notifyTime = _tzDateTimeForDay(
    date,
    prayerTime.hour,
    prayerTime.minute,
    offsetMinutes: minutesDelta,
  );
  if (!notifyTime.isAfter(tz.TZDateTime.now(tz.local))) return;

  await plugin.zonedSchedule(
    id: prayerRelativeRuleNotificationId(rule.id, prayerNotifDateStr(date)),
    title: 'Reminder',
    body: rule.title,
    scheduledDate: notifyTime,
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        _prayerChannelId,
        _prayerChannelName,
        channelDescription: _prayerChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
    androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    payload: 'reminder:${rule.id}:${rule.targetType}:${rule.targetId}',
  );
}
