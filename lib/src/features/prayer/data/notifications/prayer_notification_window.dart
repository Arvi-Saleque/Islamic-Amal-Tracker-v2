part of 'prayer_notification_scheduler.dart';

Map<String, Object?> buildPrayerStrongAlarmArguments({
  required ReminderRule rule,
  required DateTime date,
  required DateTime notifyTime,
  required String titleText,
  required String bodyText,
  required String dismissLabel,
  required String snoozeLabel,
}) {
  final dateStr = prayerNotifDateStr(date);
  final occurrenceId =
      '${rule.id}_${dateStr}_${notifyTime.hour.toString().padLeft(2, '0')}-${notifyTime.minute.toString().padLeft(2, '0')}';
  return ReminderNotificationService.buildStrongAlarmScheduleArguments(
    rule: rule,
    occurrenceId: occurrenceId,
    title: titleText,
    body: bodyText,
    triggerAtMillis: notifyTime.millisecondsSinceEpoch,
    payload: ReminderNotificationService.payloadFor(
      rule,
      triggerAt: notifyTime,
      nativeAlarmId: occurrenceId,
      occurrenceId: occurrenceId,
    ),
    dismissLabel: dismissLabel,
    snoozeLabel: snoozeLabel,
  );
}

const int prayerRelativeScheduleWindowDays = 7;

/// Native id of a prayer-relative full-screen reminder for one day. It does
/// not match the fixed-time shape, so native code never rolls it forward.
String prayerRelativeFullScreenOccurrenceId(
  ReminderRule rule,
  String dateStr,
) => '${rule.id}_${dateStr}_full_screen';

class PrayerWindowScheduleResult {
  const PrayerWindowScheduleResult({
    required this.attemptedDays,
    required this.scheduledDays,
    required this.failedDays,
  });

  const PrayerWindowScheduleResult.skipped()
    : attemptedDays = 0,
      scheduledDays = 0,
      failedDays = const [];

  final int attemptedDays;
  final int scheduledDays;
  final List<DateTime> failedDays;

  bool get isComplete => failedDays.isEmpty && scheduledDays == attemptedDays;
}

class PrayerRelativeReminderOccurrence {
  const PrayerRelativeReminderOccurrence({
    required this.date,
    required this.scheduledAt,
    required this.dateStr,
    required this.nativeRuleId,
    required this.localNotificationId,
  });

  final DateTime date;
  final DateTime scheduledAt;
  final String dateStr;
  final String nativeRuleId;
  final int localNotificationId;
}

Future<PrayerWindowScheduleResult> _scheduleWindow(
  PrayerNotificationScheduler scheduler, {
  required PrayerTimeSettings settings,
  required DateTime from,
  required List<ReminderRule> prayerRelativeRules,
}) async {
  if (prayerRelativeRules.isEmpty) {
    return const PrayerWindowScheduleResult.skipped();
  }

  final jamaahRepo = JamaahSettingsRepository(database: scheduler._database);
  final jamaahSettings = await jamaahRepo.getJamaahSettings();

  return runPrayerWindowSchedulingAttempts(
    from: from,
    days: await scheduler._windowDays(),
    scheduleDay: (date) async {
      final times = scheduler._calculateTimes(settings, date);
      // Tomorrow's Fajr is the end of tonight's Isha (before_prayer_end).
      final tomorrowTimes = scheduler._calculateTimes(
        settings,
        AppDateUtils.addCalendarDays(date, 1),
      );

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
    },
  );
}

/// Prayer reminders are scheduled [prayerRelativeScheduleWindowDays] ahead and
/// topped up every time the app runs (start-up, resume, day change). Android
/// cannot run that top-up while the app stays closed, so on the window's last
/// evening this notice asks the user to open the app once; otherwise the
/// reminders would silently stop. Every reschedule moves the notice forward,
/// so people who open the app regularly never see it.
final int prayerWindowExpiryNoticeId = _hashNotifId(
  'prayer_window_expiry_notice',
);

Future<void> _scheduleWindowExpiryNotice(
  PrayerNotificationScheduler scheduler,
  DateTime windowStart,
) async {
  final lastDay = DateTime(
    windowStart.year,
    windowStart.month,
    windowStart.day + await scheduler._windowDays() - 1,
  );
  final at = tz.TZDateTime(
    tz.local,
    lastDay.year,
    lastDay.month,
    lastDay.day,
    21,
  );
  if (!at.isAfter(tz.TZDateTime.now(tz.local))) return;

  final l10n = await _loadL10n(scheduler._database);
  await scheduler._plugin.zonedSchedule(
    id: prayerWindowExpiryNoticeId,
    title: l10n.prayerReminderWindowExpiringTitle,
    body: l10n.prayerReminderWindowExpiringBody,
    scheduledDate: at,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        ReminderNotificationService.channelSoft,
        l10n.reminderChannelSoftName,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    ),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );
}

Future<PrayerWindowScheduleResult> runPrayerWindowSchedulingAttempts({
  required DateTime from,
  required Future<void> Function(DateTime date) scheduleDay,
  int days = prayerRelativeScheduleWindowDays,
}) async {
  final failedDays = <DateTime>[];
  var scheduledDays = 0;

  for (var i = 0; i < days; i++) {
    final date = _dateOnly(AppDateUtils.addCalendarDays(from, i));
    try {
      await scheduleDay(date);
      scheduledDays++;
    } catch (error, stackTrace) {
      failedDays.add(date);
      debugPrint(
        'Prayer reminder window scheduling failed for '
        '${prayerNotifDateStr(date)}: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  return PrayerWindowScheduleResult(
    attemptedDays: days,
    scheduledDays: scheduledDays,
    failedDays: List.unmodifiable(failedDays),
  );
}

Future<void> _cancelWindow(
  FlutterLocalNotificationsPlugin plugin,
  DateTime windowStart,
  List<ReminderRule> rules,
) async {
  for (var i = 0; i < prayerRelativeScheduleWindowDays; i++) {
    final date = AppDateUtils.addCalendarDays(windowStart, i);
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
  final notifId = prayerRelativeRuleNotificationId(rule.id, dateStr);
  final deliveryMode = deliveryModeFromValue(rule.deliveryMode);
  // Always cancel a full-screen occurrence too: the rule may have switched
  // away from a full-screen mode since it was scheduled.
  try {
    const channel = MethodChannel('iam/native_alarm');
    await channel.invokeMethod('cancelFullScreenReminderOccurrence', {
      'ruleId': rule.id,
      'occurrenceId': prayerRelativeFullScreenOccurrenceId(rule, dateStr),
    });
  } catch (e) {
    debugPrint('Error cancelling full-screen reminder for ${rule.id}: $e');
  }
  if (deliveryMode.isStrong) {
    final nativeRuleId = '${rule.id}_$dateStr';
    try {
      const channel = MethodChannel('iam/native_alarm');
      await channel.invokeMethod('cancelStrongAlarmOccurrence', {
        'ruleId': rule.id,
        'occurrenceId': nativeRuleId,
      });
    } catch (e) {
      debugPrint(
        'Error cancelling native strong alarm occurrence $nativeRuleId: $e',
      );
    }
  } else {
    try {
      const channel = MethodChannel('iam/native_alarm');
      await channel.invokeMethod('cancelStandardWake', {
        'notificationId': notifId,
      });
    } catch (e) {
      debugPrint('Error cancelling standard wake alarm for $notifId: $e');
    }
  }
  await plugin.cancel(id: notifId);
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
  ReminderRule rule, {
  DateTime? notifyAt,
  DateTime? windowEnd,
  DateTime? jamaahAt,
}) async {
  return await scheduler._notificationService.resolveTitleAndBody(
    rule,
    notifyAt: notifyAt,
    windowEnd: windowEnd,
    jamaahAt: jamaahAt,
  );
}

/// Jamaah time a before/after-jamaah reminder refers to.
DateTime? _jamaahTimeForRule(ReminderRule rule, DateTime notifyTime) {
  final offset = rule.offsetMinutes ?? rule.anchorOffset ?? 0;
  return switch (rule.scheduleType) {
    'before_jamaah' => notifyTime.add(Duration(minutes: offset)),
    'after_jamaah' => notifyTime.subtract(Duration(minutes: offset)),
    _ => null,
  };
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
  // A sister's excused days (profile switch): the five core prayer
  // reminders do not ring; the azkar and her own reminders still do.
  if (rule.isCore &&
      rule.targetType == ReminderTargetType.prayer.value &&
      await isExcusedPeriodDay(scheduler._database, date)) {
    return;
  }
  final notifyTime = resolvePrayerRuleNotifyTime(
    rule,
    times,
    tomorrowTimes,
    jamaahSettings,
    date,
  );
  if (notifyTime == null) return;
  if (!notifyTime.isAfter(tz.TZDateTime.now(tz.local))) return;

  final hasExact = await _checkExactAlarmPermission(scheduler._plugin);
  final mode = hasExact
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  final l10n = await _loadL10n(scheduler._database);
  // Core prayer reminders (not Isha) say how long the prayer window has left
  // and count down to its end.
  final countdownPrayer = countdownPrayerFor(rule);
  final windowEnd = countdownPrayer == null
      ? null
      : prayerWindowEndAt(
          prayerName: countdownPrayer,
          date: date,
          times: times,
        );
  final resolved = await _resolveTitleAndBody(
    scheduler,
    rule,
    notifyAt: notifyTime,
    windowEnd: windowEnd,
    jamaahAt: _jamaahTimeForRule(rule, notifyTime),
  );
  final titleText = resolved.$1;
  final bodyText = resolved.$2;

  final deliveryMode = deliveryModeFromValue(rule.deliveryMode);
  final dateStr = prayerNotifDateStr(date);
  final notifId = prayerRelativeRuleNotificationId(rule.id, dateStr);

  final details = scheduler._notificationService.detailsForMode(
    deliveryMode: rule.deliveryMode,
    targetType: rule.targetType,
    targetId: rule.targetId,
    scheduleType: rule.scheduleType,
    categoryId: rule.categoryId,
    l10n: l10n,
    exactAlarmAllowed: hasExact,
    countdownTo: windowEnd,
    notifyAt: notifyTime,
  );

  if (deliveryMode.isFullScreen) {
    final occurrenceId = prayerRelativeFullScreenOccurrenceId(rule, dateStr);
    // The screen counts down to the end of the window itself, so its text
    // leaves out "time left in this prayer" (it was shown twice).
    final screenBody = windowEnd == null
        ? bodyText
        : (await _resolveTitleAndBody(
            scheduler,
            rule,
            notifyAt: notifyTime,
            jamaahAt: _jamaahTimeForRule(rule, notifyTime),
          )).$2;
    final payload = ReminderNotificationService.payloadFor(
      rule,
      triggerAt: notifyTime,
      notificationId: notifId,
      nativeAlarmId: occurrenceId,
      occurrenceId: occurrenceId,
    );
    final success = await scheduler._notificationService
        .scheduleFullScreenReminder(
          rule: rule,
          occurrenceId: occurrenceId,
          notificationId: notifId,
          triggerAt: notifyTime,
          title: titleText,
          body: screenBody,
          payload: payload,
          l10n: l10n,
          windowEnd: windowEnd,
        );
    if (success) return;
    debugPrint(
      'Native full-screen scheduling failed for ${rule.id}; using local '
      'notification fallback.',
    );
  }

  if (deliveryMode.isStrong) {
    var success = false;
    try {
      const channel = MethodChannel('iam/native_alarm');
      debugPrint(
        'Scheduling native alarm labels: dismiss=${l10n.dismissAction}, snooze=${l10n.snoozeAction}',
      );
      final args = buildPrayerStrongAlarmArguments(
        rule: rule,
        date: date,
        notifyTime: notifyTime,
        titleText: titleText,
        bodyText: bodyText,
        dismissLabel: l10n.dismissAction,
        snoozeLabel: l10n.snoozeAction,
      );
      final resMap = await channel.invokeMapMethod<String, dynamic>(
        'scheduleStrongAlarm',
        args,
      );
      success = resMap?['success'] as bool? ?? false;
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

  final payload = ReminderNotificationService.payloadFor(
    rule,
    triggerAt: notifyTime,
    notificationId: notifId,
  );
  await scheduler._notificationService.schedulePluginNotification(
    () => scheduler._plugin.zonedSchedule(
      id: notifId,
      title: titleText,
      body: bodyText,
      scheduledDate: notifyTime,
      notificationDetails: NotificationDetails(
        android: details,
        iOS: darwinDetailsForMode(rule.deliveryMode),
      ),
      androidScheduleMode: mode,
      payload: payload,
    ),
  );

  if (!deliveryMode.isStrong && !deliveryMode.isFullScreen) {
    final wakeSuccess = await scheduler._notificationService
        .scheduleStandardWakeForRule(
          rule: rule,
          notificationId: notifId,
          triggerAt: notifyTime,
          title: titleText,
          body: bodyText,
          payload: payload,
        );
    if (!wakeSuccess) {
      debugPrint(
        'Standard wake helper failed for prayer-relative rule=${rule.id} '
        'notification=$notifId; local notification remains scheduled.',
      );
    }
  }
}
