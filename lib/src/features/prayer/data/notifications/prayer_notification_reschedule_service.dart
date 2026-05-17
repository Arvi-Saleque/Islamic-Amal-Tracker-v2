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
    int daysAhead = 2,
  }) async {
    if (!settings.hasLocation) return;
    await _ensureInitialized();

    final today = DateTime.now();
    for (var i = 0; i < daysAhead; i++) {
      final date = _dateOnly(today.add(Duration(days: i)));
      try {
        final times = await _service.fetchPrayerTimes(
          date: date,
          settings: settings,
        );
        await _scheduleDayRule(_plugin, rule, times, date);
      } catch (_) {
        // Best-effort
      }
    }
  }

  /// Cancel all rolling-window notifications for a specific rule.
  Future<void> cancelPrayerRelativeRuleForDays(
    String ruleId, {
    int daysAhead = 7,
  }) async {
    await _ensureInitialized();
    final today = DateTime.now();
    for (var i = 0; i < daysAhead; i++) {
      final dateStr = prayerNotifDateStr(today.add(Duration(days: i)));
      await _plugin.cancel(
        id: prayerRelativeRuleNotificationId(ruleId, dateStr),
      );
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
