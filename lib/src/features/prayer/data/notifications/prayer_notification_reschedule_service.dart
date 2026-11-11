part of 'prayer_notification_scheduler.dart';

const _kLastWindowDayKey = 'prayer.notify.last_window_day';

class PrayerNotificationRescheduleOutcome {
  const PrayerNotificationRescheduleOutcome.complete({this.windowResult})
    : error = null;

  const PrayerNotificationRescheduleOutcome.partial({
    this.windowResult,
    this.error,
  });

  final PrayerWindowScheduleResult? windowResult;
  final Object? error;

  bool get isComplete =>
      error == null && (windowResult == null || windowResult!.isComplete);

  bool get hasPartialFailure => !isComplete;
}

Future<PrayerNotificationRescheduleOutcome> runPrayerWindowReschedule(
  Future<PrayerWindowScheduleResult> Function() operation,
) async {
  try {
    final result = await operation();
    return result.isComplete
        ? PrayerNotificationRescheduleOutcome.complete(windowResult: result)
        : PrayerNotificationRescheduleOutcome.partial(windowResult: result);
  } catch (error, stackTrace) {
    debugPrint('Prayer reminder rescheduling failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    return PrayerNotificationRescheduleOutcome.partial(error: error);
  }
}

Future<PrayerNotificationRescheduleOutcome> runPrayerRescheduleAction(
  Future<void> Function() operation,
) async {
  try {
    await operation();
    return const PrayerNotificationRescheduleOutcome.complete();
  } catch (error, stackTrace) {
    debugPrint('Prayer reminder rescheduling failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    return PrayerNotificationRescheduleOutcome.partial(error: error);
  }
}

extension PrayerNotificationSchedulerRescheduleExtension
    on PrayerNotificationScheduler {
  /// Schedules the full rolling window (today + 6 days) unless already done
  /// today. Cancels the old window first if a previous one was recorded.
  ///
  /// Pass [force] = true to bypass the once-per-day guard, e.g. after the
  /// user changes their prayer location or calculation settings.
  Future<PrayerWindowScheduleResult> scheduleIfNeeded({
    required PrayerTimeSettings settings,
    List<ReminderRule> prayerRelativeRules = const [],
    bool force = false,
  }) async {
    if (!settings.hasLocation) {
      return const PrayerWindowScheduleResult.skipped();
    }
    await _ensureInitialized();

    final today = _dateOnly(DateTime.now());
    final lastWindow = await _getLastWindowDay(_database);

    if (!force && lastWindow != null && _dateOnly(lastWindow) == today) {
      return const PrayerWindowScheduleResult.skipped();
    }

    if (lastWindow != null) {
      await _cancelWindow(_plugin, lastWindow, prayerRelativeRules);
    }

    await clearPrayerWindowDayForRetry(_database);
    final result = await _scheduleWindow(
      this,
      settings: settings,
      from: today,
      prayerRelativeRules: prayerRelativeRules,
    );
    await savePrayerWindowDayIfComplete(
      database: _database,
      date: today,
      result: result,
    );

    // Warn on the last scheduled day in case the app is not opened again;
    // every reschedule moves the notice forward.
    try {
      if (result.scheduledDays > 0) {
        await _scheduleWindowExpiryNotice(this, today);
      } else if (prayerRelativeRules.isEmpty) {
        // No prayer reminders left to keep alive.
        await _plugin.cancel(id: prayerWindowExpiryNoticeId);
      }
    } catch (error) {
      debugPrint('Prayer reminder expiry notice update failed: $error');
    }

    if (!result.isComplete) {
      debugPrint(
        'Prayer reminder window remains incomplete; '
        'the daily success marker was not saved. Failed days: '
        '${result.failedDays.map(prayerNotifDateStr).join(', ')}',
      );
    }

    return result;
  }

  /// Schedule a single prayer-relative rule for [daysAhead] days starting
  /// today. Call this immediately after the user saves a new prayer-relative
  /// reminder so it fires without waiting until the next app-start window.
  Future<void> scheduleRuleForDays(
    ReminderRule rule,
    PrayerTimeSettings settings, {
    int? daysAhead,
  }) async {
    if (!settings.hasLocation) return;
    await _ensureInitialized();
    final days = daysAhead ?? await _windowDays();

    final jamaahRepo = JamaahSettingsRepository(database: _database);
    final jamaahSettings = await jamaahRepo.getJamaahSettings();

    final today = DateTime.now();
    Object? firstError;
    StackTrace? firstStackTrace;
    for (var i = 0; i < days; i++) {
      final date = _dateOnly(AppDateUtils.addCalendarDays(today, i));
      try {
        final times = _calculateTimes(settings, date);
        final tomorrowTimes = _calculateTimes(
          settings,
          AppDateUtils.addCalendarDays(date, 1),
        );

        await _scheduleDayRule(
          this,
          rule,
          times,
          tomorrowTimes,
          jamaahSettings,
          date,
        );
      } catch (error, stackTrace) {
        firstError ??= error;
        firstStackTrace ??= stackTrace;
        debugPrint(
          'Prayer-relative reminder scheduling failed for '
          '${prayerNotifDateStr(date)}: $error',
        );
      }
    }

    if (firstError != null) {
      Error.throwWithStackTrace(firstError, firstStackTrace!);
    }
  }

  /// Cancel all rolling-window notifications for a specific rule.
  Future<void> cancelPrayerRelativeRuleForDays(
    ReminderRule rule, {
    int daysAhead = prayerRelativeScheduleWindowDays,
  }) async {
    await _ensureInitialized();
    final today = DateTime.now();
    for (var i = 0; i < daysAhead; i++) {
      final dateStr = prayerNotifDateStr(
        AppDateUtils.addCalendarDays(today, i),
      );
      await _cancelPrayerRelativeRuleInstance(_plugin, rule, dateStr);
    }
  }

  /// Reschedules all prayer-linked reminders.
  Future<PrayerWindowScheduleResult> rescheduleAllPrayerLinked({
    required PrayerTimeSettings settings,
    required List<ReminderRule> prayerRelativeRules,
  }) {
    return scheduleIfNeeded(
      settings: settings,
      prayerRelativeRules: prayerRelativeRules,
      force: true,
    );
  }

  /// Reschedules only reminders linked to the affected prayer whose Jama'ah settings changed.
  Future<PrayerWindowScheduleResult> rescheduleJamaahRemindersForPrayer({
    required String prayer,
    required PrayerTimeSettings settings,
    required JamaahSettings jamaahSettings,
    required List<ReminderRule> prayerRelativeRules,
  }) async {
    await _ensureInitialized();
    final today = _dateOnly(DateTime.now());

    // Find rules affected by this specific prayer and Jama'ah scheduling type
    final affectedRules = prayerRelativeRules.where((rule) {
      final anchor = rule.prayerName ?? rule.anchorPrayer;
      final scheduleType = rule.scheduleType;
      return anchor == prayer &&
          (scheduleType == ReminderScheduleType.beforeJamaah.value ||
              scheduleType == ReminderScheduleType.afterJamaah.value);
    }).toList();

    if (affectedRules.isEmpty) {
      return const PrayerWindowScheduleResult.skipped();
    }

    // 1. Cancel only these specific rules over the rolling window.
    for (var i = 0; i < prayerRelativeScheduleWindowDays; i++) {
      final date = AppDateUtils.addCalendarDays(today, i);
      final dateStr = prayerNotifDateStr(date);
      for (final rule in affectedRules) {
        await _cancelPrayerRelativeRuleInstance(_plugin, rule, dateStr);
      }
    }

    // 2. Reschedule only these specific rules over the rolling window and
    // expose incomplete days to callers instead of silently discarding them.
    return runPrayerWindowSchedulingAttempts(
      from: today,
      days: await _windowDays(),
      scheduleDay: (date) async {
        final times = _calculateTimes(settings, date);
        final tomorrowTimes = _calculateTimes(
          settings,
          AppDateUtils.addCalendarDays(date, 1),
        );

        for (final rule in affectedRules) {
          await _scheduleDayRule(
            this,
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

  Future<List<PrayerRelativeReminderOccurrence>>
  debugNextPrayerRelativeOccurrences(
    ReminderRule rule,
    PrayerTimeSettings settings, {
    int daysAhead = prayerRelativeScheduleWindowDays,
  }) async {
    if (!settings.hasLocation) {
      return const <PrayerRelativeReminderOccurrence>[];
    }
    await _ensureInitialized();

    final jamaahRepo = JamaahSettingsRepository(database: _database);
    final jamaahSettings = await jamaahRepo.getJamaahSettings();
    final today = _dateOnly(DateTime.now());
    final occurrences = <PrayerRelativeReminderOccurrence>[];

    for (var i = 0; i < daysAhead; i++) {
      final date = AppDateUtils.addCalendarDays(today, i);
      try {
        final times = _calculateTimes(settings, date);
        final tomorrowTimes = _calculateTimes(
          settings,
          AppDateUtils.addCalendarDays(date, 1),
        );

        final scheduledAt = resolvePrayerRuleNotifyTime(
          rule,
          times,
          tomorrowTimes,
          jamaahSettings,
          date,
        );
        if (scheduledAt == null || !scheduledAt.isAfter(DateTime.now())) {
          continue;
        }
        final dateStr = prayerNotifDateStr(date);
        occurrences.add(
          PrayerRelativeReminderOccurrence(
            date: date,
            scheduledAt: scheduledAt,
            dateStr: dateStr,
            nativeRuleId: '${rule.id}_$dateStr',
            localNotificationId: prayerRelativeRuleNotificationId(
              rule.id,
              dateStr,
            ),
          ),
        );
      } catch (_) {
        // Best-effort diagnostics; failed days are omitted.
      }
    }

    return occurrences;
  }
}

/// Resolves the exact local time used by prayer-relative scheduling.
tz.TZDateTime? resolvePrayerRuleNotifyTime(
  ReminderRule rule,
  DailyPrayerTimes times,
  DailyPrayerTimes? tomorrowTimes,
  JamaahSettings jamaahSettings,
  DateTime date,
) {
  final anchor = rule.prayerName ?? rule.anchorPrayer;
  final offset = rule.offsetMinutes ?? rule.anchorOffset;
  if (anchor == null || offset == null || !rule.isEnabled) return null;

  final scheduleType = ReminderScheduleType.values.firstWhere(
    (t) => t.value == rule.scheduleType,
    orElse: () => ReminderScheduleType.afterPrayer,
  );

  TimeOfDay? anchorTime;
  var anchorDate = date;
  var anchorTimezone = times.timezone;
  if (scheduleType == ReminderScheduleType.beforeJamaah ||
      scheduleType == ReminderScheduleType.afterJamaah ||
      rule.scheduleType == 'before_jamaah' ||
      rule.scheduleType == 'after_jamaah') {
    anchorTime = _jamaahTimeForName(anchor, date, jamaahSettings);
  } else if (scheduleType == ReminderScheduleType.beforePrayerEnd ||
      rule.scheduleType == 'before_prayer_end') {
    final prayerEnd = resolvePrayerEndAnchor(
      prayerName: anchor,
      prayerDate: date,
      prayerTimes: times,
      nextDayPrayerTimes: tomorrowTimes,
    );
    anchorTime = prayerEnd?.time;
    if (prayerEnd != null) {
      anchorDate = prayerEnd.date;
      if (!AppDateUtils.isSameDate(anchorDate, date) && tomorrowTimes != null) {
        anchorTimezone = tomorrowTimes.timezone;
      }
    }
  } else {
    anchorTime = _prayerTimeForName(anchor, times);
  }

  if (anchorTime == null) return null;

  final minutesDelta = switch (scheduleType) {
    ReminderScheduleType.beforePrayer => -offset,
    ReminderScheduleType.beforePrayerStart => -offset,
    ReminderScheduleType.beforePrayerEnd => -offset,
    ReminderScheduleType.beforeJamaah => -offset,
    ReminderScheduleType.afterPrayer => offset,
    ReminderScheduleType.afterPrayerStart => offset,
    ReminderScheduleType.afterJamaah => offset,
    _ => offset,
  };

  return _tzDateTimeForDay(
    anchorDate,
    anchorTime.hour,
    anchorTime.minute,
    timezone: anchorTimezone,
    offsetMinutes: minutesDelta,
  );
}

Future<DateTime?> _getLastWindowDay(AppDatabase database) async {
  final value = await SyncMetadataDao(database).getValue(_kLastWindowDayKey);
  if (value == null) return null;
  return DateTime.tryParse(value);
}

Future<void> _saveLastWindowDay(AppDatabase database, DateTime date) async {
  await SyncMetadataDao(
    database,
  ).setValue(_kLastWindowDayKey, prayerNotifDateStr(date));
}

Future<void> clearPrayerWindowDayForRetry(AppDatabase database) async {
  await SyncMetadataDao(database).removeValue(_kLastWindowDayKey);
}

Future<void> savePrayerWindowDayIfComplete({
  required AppDatabase database,
  required DateTime date,
  required PrayerWindowScheduleResult result,
}) async {
  if (!result.isComplete) return;
  await _saveLastWindowDay(database, date);
}
