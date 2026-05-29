part of 'prayer_notification_scheduler.dart';

const int prayerRelativeScheduleWindowDays = 7;

Future<void> _scheduleWindow(
  PrayerNotificationScheduler scheduler, {
  required PrayerTimeSettings settings,
  required DateTime from,
  required List<ReminderRule> prayerRelativeRules,
}) async {
  final jamaahRepo = JamaahSettingsRepository(database: scheduler._database);
  final jamaahSettings = await jamaahRepo.getJamaahSettings();

  for (var i = 0; i < prayerRelativeScheduleWindowDays; i++) {
    final date = from.add(Duration(days: i));
    try {
      final times = await scheduler._service.fetchPrayerTimes(
        date: date,
        settings: settings,
      );

      // Best effort tomorrow times for before_prayer_end calculation
      DailyPrayerTimes? tomorrowTimes;
      try {
        tomorrowTimes = await scheduler._service.fetchPrayerTimes(
          date: date.add(const Duration(days: 1)),
          settings: settings,
        );
      } catch (_) {}

      for (final rule in prayerRelativeRules) {
        await _scheduleDayRule(
          scheduler,
          rule,
          times,
          tomorrowTimes,
          jamaahSettings,
          date,
        );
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
  for (var i = 0; i < prayerRelativeScheduleWindowDays; i++) {
    final date = windowStart.add(Duration(days: i));
    final dateStr = prayerNotifDateStr(date);

    // Legacy default notification cancellation (for users upgrading to smart reminders)
    for (final prayer in _defaultPrayerOffsets.keys) {
      await plugin.cancel(id: _defaultPrayerNotificationId(prayer, dateStr));
    }
    await plugin.cancel(id: _dhikrNotificationId('morning', dateStr));
    await plugin.cancel(id: _dhikrNotificationId('evening', dateStr));

    for (final rule in rules) {
      await _cancelPrayerRelativeRuleInstance(plugin, rule, dateStr);
    }
  }
}

Future<void> _cancelPrayerRelativeRuleInstance(
  FlutterLocalNotificationsPlugin plugin,
  ReminderRule rule,
  String dateStr,
) async {
  if (rule.deliveryMode == DeliveryMode.strongAlarm.value) {
    final nativeRuleId = '${rule.id}_$dateStr';
    try {
      const channel = MethodChannel('iam/native_alarm');
      await channel.invokeMethod('cancelStrongAlarm', {'ruleId': nativeRuleId});
    } catch (e) {
      debugPrint('Error cancelling native strong alarm $nativeRuleId: $e');
    }
  }
  await plugin.cancel(id: prayerRelativeRuleNotificationId(rule.id, dateStr));
}

Future<bool> _checkExactAlarmPermission(
  FlutterLocalNotificationsPlugin plugin,
) async {
  final androidPlugin = plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  if (androidPlugin != null) {
    final enabled = await androidPlugin.canScheduleExactNotifications();
    return enabled ?? false;
  }
  return true;
}

Future<AppLocalizations> _loadL10n(AppDatabase db) async {
  return loadBackgroundL10n(db);
}

Future<(String, String)> _resolveTitleAndBody(
  PrayerNotificationScheduler scheduler,
  ReminderRule rule,
) async {
  return await scheduler._notificationService.resolveTitleAndBody(rule);
}

Future<void> _scheduleDayRule(
  PrayerNotificationScheduler scheduler,
  ReminderRule rule,
  DailyPrayerTimes times,
  DailyPrayerTimes? tomorrowTimes,
  JamaahSettings jamaahSettings,
  DateTime date,
) async {
  final anchor = rule.prayerName ?? rule.anchorPrayer;
  final offset = rule.offsetMinutes ?? rule.anchorOffset;
  if (anchor == null || offset == null || !rule.isEnabled) return;

  final scheduleType = ReminderScheduleType.values.firstWhere(
    (t) => t.value == rule.scheduleType,
    orElse: () => ReminderScheduleType.afterPrayer,
  );

  TimeOfDay? anchorTime;
  if (scheduleType == ReminderScheduleType.beforeJamaah ||
      scheduleType == ReminderScheduleType.afterJamaah ||
      rule.scheduleType == 'before_jamaah' ||
      rule.scheduleType == 'after_jamaah') {
    anchorTime = _jamaahTimeForName(anchor, date, jamaahSettings);
  } else if (scheduleType == ReminderScheduleType.beforePrayerEnd ||
      rule.scheduleType == 'before_prayer_end') {
    anchorTime = _prayerEndTimeForName(anchor, times, tomorrowTimes);
  } else {
    anchorTime = _prayerTimeForName(anchor, times);
  }

  if (anchorTime == null) return;

  final minutesDelta = switch (scheduleType) {
    ReminderScheduleType.beforePrayer => -offset,
    ReminderScheduleType.beforePrayerStart => -offset,
    ReminderScheduleType.beforePrayerEnd => -offset,
    ReminderScheduleType.beforeJamaah => -offset,
    ReminderScheduleType.afterPrayer => offset,
    ReminderScheduleType.afterPrayerStart => offset,
    ReminderScheduleType.afterJamaah => offset,
    _ => offset, // Fallback
  };

  final notifyTime = _tzDateTimeForDay(
    date,
    anchorTime.hour,
    anchorTime.minute,
    offsetMinutes: minutesDelta,
  );
  if (!notifyTime.isAfter(tz.TZDateTime.now(tz.local))) return;

  final hasExact = await _checkExactAlarmPermission(scheduler._plugin);
  final mode = hasExact
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  final l10n = await _loadL10n(scheduler._database);
  final resolved = await _resolveTitleAndBody(scheduler, rule);
  final titleText = resolved.$1;
  final bodyText = resolved.$2;

  final details = scheduler._notificationService.detailsForMode(
    deliveryMode: rule.deliveryMode,
    targetType: rule.targetType,
    targetId: rule.targetId,
    scheduleType: rule.scheduleType,
    categoryId: rule.categoryId,
    l10n: l10n,
    exactAlarmAllowed: hasExact,
  );

  if (rule.deliveryMode == DeliveryMode.strongAlarm.value) {
    var success = false;
    try {
      const channel = MethodChannel('iam/native_alarm');
      final dateStr = prayerNotifDateStr(date);
      debugPrint(
        'Scheduling native alarm labels: dismiss=${l10n.dismissAction}, snooze=${l10n.snoozeAction}',
      );
      final res = await channel.invokeMethod<bool>('scheduleStrongAlarm', {
        'ruleId': '${rule.id}_$dateStr',
        'title': titleText,
        'body': bodyText,
        'triggerAtMillis': notifyTime.millisecondsSinceEpoch,
        'payload': ReminderNotificationService.payloadFor(rule),
        'dismissLabel': l10n.dismissAction,
        'snoozeLabel': l10n.snoozeAction,
        'snoozeMinutes': snoozeMinutesForRule(rule),
      });
      success = res ?? false;
    } catch (e) {
      debugPrint('Error scheduling native strong alarm: $e');
    }
    if (success) {
      return;
    }
    debugPrint(
      'Native exact scheduling failed or returned false. Falling back to local zonedSchedule.',
    );
  }

  await scheduler._plugin.zonedSchedule(
    id: prayerRelativeRuleNotificationId(rule.id, prayerNotifDateStr(date)),
    title: titleText,
    body: bodyText,
    scheduledDate: notifyTime,
    notificationDetails: NotificationDetails(android: details),
    androidScheduleMode: mode,
    payload: ReminderNotificationService.payloadFor(rule),
  );
}
