import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../reminders/data/reminder_repository.dart';
import 'prayer_settings_repository.dart';
import 'prayer_time_models.dart';
import 'prayer_time_service.dart';

const _kLastWindowDayKey = 'prayer.notify.last_window_day';
const _kWindowDays = 7;

// Default offsets (minutes AFTER prayer time) for default prayer notifications.
const _defaultPrayerOffsets = {
  'fajr': 5,
  'dhuhr': 60,
  'asr': 15,
  'maghrib': 10,
  'isha': 30,
};

final prayerNotificationSchedulerProvider =
    Provider<PrayerNotificationScheduler>((ref) {
      return PrayerNotificationScheduler(
        database: ref.read(appDatabaseProvider),
        prayerTimeService: ref.read(prayerTimeServiceProvider),
      );
    });

/// Watches prayer settings + prayer-relative rules and triggers the rolling
/// window scheduler whenever settings are available.
final prayerWindowScheduleProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  final settings = await ref.watch(prayerTimeSettingsProvider.future);
  if (!settings.hasLocation) return;

  final scheduler = ref.read(prayerNotificationSchedulerProvider);
  final rules = await ref
      .read(reminderRepositoryProvider)
      .getPrayerRelativeRules();

  await scheduler.scheduleIfNeeded(
    settings: settings,
    prayerRelativeRules: rules,
  );
});

/// Schedules the rolling 7-day window of prayer-time notifications.
///
/// Handles three kinds of notifications:
/// - Default prayer notifications (fired a few minutes after each prayer).
/// - Default dhikr reminders (morning = Fajr+30, evening = Maghrib+30).
/// - User-configured prayer-relative reminder rules.
class PrayerNotificationScheduler {
  PrayerNotificationScheduler({
    required AppDatabase database,
    PrayerTimeService? prayerTimeService,
    FlutterLocalNotificationsPlugin? plugin,
  }) : _database = database,
       _service = prayerTimeService ?? PrayerTimeService(),
       _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final AppDatabase _database;
  final PrayerTimeService _service;
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const _prayerChannelId = 'prayer_times';
  static const _prayerChannelName = 'Prayer times';
  static const _prayerChannelDesc = 'Notifications at or near prayer times.';
  static const _dhikrChannelId = 'dhikr_times';
  static const _dhikrChannelName = 'Dhikr reminders';
  static const _dhikrChannelDesc = 'Morning and evening dhikr reminders.';

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    _initialized = true;
  }

  /// Schedules the full rolling window (today + 6 days) unless already done
  /// today.  Cancels the old window first if a previous one was recorded.
  Future<void> scheduleIfNeeded({
    required PrayerTimeSettings settings,
    List<ReminderRule> prayerRelativeRules = const [],
  }) async {
    if (!settings.hasLocation) return;
    await _ensureInitialized();

    final today = _dateOnly(DateTime.now());
    final lastWindow = await _getLastWindowDay();

    if (lastWindow != null && _dateOnly(lastWindow) == today) return;

    if (lastWindow != null) {
      await _cancelWindow(lastWindow);
    }

    await _scheduleWindow(
      settings: settings,
      from: today,
      prayerRelativeRules: prayerRelativeRules,
    );

    await _saveLastWindowDay(today);
  }

  /// Schedule a single prayer-relative rule for [daysAhead] days starting
  /// today.  Call this immediately after the user saves a new prayer-relative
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
        await _scheduleDayRule(rule, times, date);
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

  // ───────────────────── private helpers ─────────────────────

  Future<void> _scheduleWindow({
    required PrayerTimeSettings settings,
    required DateTime from,
    required List<ReminderRule> prayerRelativeRules,
  }) async {
    for (var i = 0; i < _kWindowDays; i++) {
      final date = from.add(Duration(days: i));
      try {
        final times = await _service.fetchPrayerTimes(
          date: date,
          settings: settings,
        );
        await _scheduleDayDefault(times, date);
        for (final rule in prayerRelativeRules) {
          await _scheduleDayRule(rule, times, date);
        }
      } catch (_) {
        // Best-effort — continue even if one day fails
      }
    }
  }

  Future<void> _cancelWindow(DateTime windowStart) async {
    for (var i = 0; i < _kWindowDays; i++) {
      final date = windowStart.add(Duration(days: i));
      final dateStr = prayerNotifDateStr(date);
      for (final prayer in _defaultPrayerOffsets.keys) {
        await _plugin.cancel(id: _defaultPrayerNotificationId(prayer, dateStr));
      }
      await _plugin.cancel(id: _dhikrNotificationId('morning', dateStr));
      await _plugin.cancel(id: _dhikrNotificationId('evening', dateStr));
    }
  }

  Future<void> _scheduleDayDefault(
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
      await _plugin.zonedSchedule(
        id: _defaultPrayerNotificationId(prayer, dateStr),
        title: label,
        body: offsetMin > 0 ? "$offsetMin min since $label" : "$label time",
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
      await _plugin.zonedSchedule(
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
      await _plugin.zonedSchedule(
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

    await _plugin.zonedSchedule(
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

  Future<DateTime?> _getLastWindowDay() async {
    final row = await (_database.select(
      _database.appSettings,
    )..where((s) => s.key.equals(_kLastWindowDayKey))).getSingleOrNull();
    if (row == null) return null;
    return DateTime.tryParse(row.value);
  }

  Future<void> _saveLastWindowDay(DateTime date) async {
    await _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: _kLastWindowDayKey,
            value: prayerNotifDateStr(date),
            updatedAt: DateTime.now(),
          ),
        );
  }
}

// ───────────────────── Public utilities ─────────────────────

/// Human-readable label for a prayer name key (e.g. 'fajr' → 'Fajr').
String prayerLabel(String name) {
  return switch (name) {
    'fajr' => 'Fajr',
    'dhuhr' => 'Dhuhr',
    'asr' => 'Asr',
    'maghrib' => 'Maghrib',
    'isha' => 'Isha',
    _ => name,
  };
}

/// ISO date string used as part of notification IDs (e.g. '2025-05-20').
String prayerNotifDateStr(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Deterministic notification ID for a user prayer-relative rule on a given date.
int prayerRelativeRuleNotificationId(String ruleId, String dateStr) =>
    _hashNotifId('prel:$ruleId:$dateStr');

// ───────────────────── Private utilities ─────────────────────

TimeOfDay? _prayerTimeForName(String name, DailyPrayerTimes times) {
  return switch (name) {
    'fajr' => times.fajr,
    'dhuhr' => times.dhuhr,
    'asr' => times.asr,
    'maghrib' => times.maghrib,
    'isha' => times.isha,
    _ => null,
  };
}

tz.TZDateTime _tzDateTimeForDay(
  DateTime date,
  int hour,
  int minute, {
  int offsetMinutes = 0,
}) {
  final base = tz.TZDateTime(
    tz.local,
    date.year,
    date.month,
    date.day,
    hour,
    minute,
  );
  return offsetMinutes == 0 ? base : base.add(Duration(minutes: offsetMinutes));
}

DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

int _hashNotifId(String key) {
  final hash = key.codeUnits.fold<int>(0, (v, c) => (v * 31 + c) & 0x7fffffff);
  return hash == 0 ? 999 : hash;
}

int _defaultPrayerNotificationId(String prayer, String dateStr) =>
    _hashNotifId('def_prayer:$prayer:$dateStr');

int _dhikrNotificationId(String type, String dateStr) =>
    _hashNotifId('def_dhikr:$type:$dateStr');
