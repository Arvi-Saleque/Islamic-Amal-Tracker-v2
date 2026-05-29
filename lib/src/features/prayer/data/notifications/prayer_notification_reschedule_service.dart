part of 'prayer_notification_scheduler.dart';

const _kLastWindowDayKey = 'prayer.notify.last_window_day';

extension PrayerNotificationSchedulerRescheduleExtension
    on PrayerNotificationScheduler {
  /// Schedules the full rolling window (today + 6 days) unless already done
  /// today. Cancels the old window first if a previous one was recorded.
  ///
  /// Pass [force] = true to bypass the once-per-day guard, e.g. after the
  /// user changes their prayer location or calculation settings.
  Future<void> scheduleIfNeeded({
    required PrayerTimeSettings settings,
    List<ReminderRule> prayerRelativeRules = const [],
    bool force = false,
  }) async {
    if (!settings.hasLocation) return;
    await _ensureInitialized();

    final today = _dateOnly(DateTime.now());
    final lastWindow = await _getLastWindowDay(_database);

    if (!force && lastWindow != null && _dateOnly(lastWindow) == today) return;

    if (lastWindow != null) {
      await _cancelWindow(_plugin, lastWindow, prayerRelativeRules);
    }

    await _scheduleWindow(
      this,
      settings: settings,
      from: today,
      prayerRelativeRules: prayerRelativeRules,
    );

    await _saveLastWindowDay(_database, today);
  }

  /// Schedule a single prayer-relative rule for [daysAhead] days starting
  /// today. Call this immediately after the user saves a new prayer-relative
  /// reminder so it fires without waiting until the next app-start window.
  Future<void> scheduleRuleForDays(
    ReminderRule rule,
    PrayerTimeSettings settings, {
    int daysAhead = prayerRelativeScheduleWindowDays,
  }) async {
    if (!settings.hasLocation) return;
    await _ensureInitialized();

    final jamaahRepo = JamaahSettingsRepository(database: _database);
    final jamaahSettings = await jamaahRepo.getJamaahSettings();

    final today = DateTime.now();
    for (var i = 0; i < daysAhead; i++) {
      final date = _dateOnly(today.add(Duration(days: i)));
      try {
        final times = await _service.fetchPrayerTimes(
          date: date,
          settings: settings,
        );

        DailyPrayerTimes? tomorrowTimes;
        try {
          tomorrowTimes = await _service.fetchPrayerTimes(
            date: date.add(const Duration(days: 1)),
            settings: settings,
          );
        } catch (_) {}

        await _scheduleDayRule(
          this,
          rule,
          times,
          tomorrowTimes,
          jamaahSettings,
          date,
        );
      } catch (_) {
        // Best-effort
      }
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
      final dateStr = prayerNotifDateStr(today.add(Duration(days: i)));
      await _cancelPrayerRelativeRuleInstance(_plugin, rule, dateStr);
    }
  }

  /// Reschedules all prayer-linked reminders.
  Future<void> rescheduleAllPrayerLinked({
    required PrayerTimeSettings settings,
    required List<ReminderRule> prayerRelativeRules,
  }) async {
    await scheduleIfNeeded(
      settings: settings,
      prayerRelativeRules: prayerRelativeRules,
      force: true,
    );
  }

  /// Reschedules only reminders linked to the affected prayer whose Jama'ah settings changed.
  Future<void> rescheduleJamaahRemindersForPrayer({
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

    if (affectedRules.isEmpty) return;

    // 1. Cancel only these specific rules over the rolling window.
    for (var i = 0; i < prayerRelativeScheduleWindowDays; i++) {
      final date = today.add(Duration(days: i));
      final dateStr = prayerNotifDateStr(date);
      for (final rule in affectedRules) {
        await _cancelPrayerRelativeRuleInstance(_plugin, rule, dateStr);
      }
    }

    // 2. Reschedule only these specific rules over the rolling window.
    for (var i = 0; i < prayerRelativeScheduleWindowDays; i++) {
      final date = today.add(Duration(days: i));
      try {
        final times = await _service.fetchPrayerTimes(
          date: date,
          settings: settings,
        );

        DailyPrayerTimes? tomorrowTimes;
        try {
          tomorrowTimes = await _service.fetchPrayerTimes(
            date: date.add(const Duration(days: 1)),
            settings: settings,
          );
        } catch (_) {}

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
      } catch (_) {
        // Best-effort
      }
    }
  }
}

Future<DateTime?> _getLastWindowDay(AppDatabase database) async {
  final row = await (database.select(
    database.appSettings,
  )..where((s) => s.key.equals(_kLastWindowDayKey))).getSingleOrNull();
  if (row == null) return null;
  return DateTime.tryParse(row.value);
}

Future<void> _saveLastWindowDay(AppDatabase database, DateTime date) async {
  await database
      .into(database.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(
          key: _kLastWindowDayKey,
          value: prayerNotifDateStr(date),
          updatedAt: DateTime.now(),
        ),
      );
}
