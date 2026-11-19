import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/localization/locale_controller.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../prayer/data/excused_period_service.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../../../prayer/data/prayer_time_anchor.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/data/prayer_time_zone.dart';
import '../../../prayer/data/notifications/prayer_notification_scheduler.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
import '../../data/jamaah_core_reminders.dart';
import '../../data/reminder_notification_service.dart';
import '../../data/reminder_repository.dart';
import '../../data/reminder_category_repository.dart';
import '../../data/reminder_presets.dart';
import '../../data/smart_reminder_event_repository.dart';
import '../../data/today_reminder_occurrences.dart';
import '../../../prayer/data/jamaah_settings_repository.dart';
import '../../data/smart_reminder_engine.dart';
import '../../../tracker/data/tracker_repository.dart';

final activeTrackerItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  return ref.watch(trackerRepositoryProvider).watchAllActiveTrackerItems();
});

final activeDuaEntriesProvider = StreamProvider<List<DuaEntry>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.duaEntries).watch();
});

final allRemindersProvider = StreamProvider<List<ReminderRule>>((ref) {
  return ref.watch(reminderRepositoryProvider).watchAllActiveRules();
});

final notificationPermissionProvider =
    NotifierProvider<NotificationPermissionNotifier, bool>(
      NotificationPermissionNotifier.new,
    );

class NotificationPermissionNotifier extends Notifier<bool>
    with WidgetsBindingObserver {
  @override
  bool build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
    });
    Future.microtask(_init);
    return true;
  }

  Future<void> _init() async {
    await checkPermission();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkPermission();
    }
  }

  Future<void> checkPermission() async {
    final service = ref.read(reminderNotificationServiceProvider);
    state = await service.areNotificationsAllowed();
  }

  Future<void> requestPermission() async {
    final service = ref.read(reminderNotificationServiceProvider);
    state = await service.requestNotificationPermission();
  }
}

final exactAlarmPermissionProvider =
    NotifierProvider<ExactAlarmPermissionNotifier, bool>(
      ExactAlarmPermissionNotifier.new,
    );

class ExactAlarmPermissionNotifier extends Notifier<bool>
    with WidgetsBindingObserver {
  @override
  bool build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
    });
    Future.microtask(_init);
    return true;
  }

  Future<void> _init() async {
    await checkPermission();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkPermission();
    }
  }

  Future<void> checkPermission() async {
    final service = ref.read(reminderNotificationServiceProvider);
    state = await service.canScheduleExactAlarms();
  }

  /// Opens the system page for exact alarms. That call returns before the
  /// user decides, so rescheduling here would still be inexact; the
  /// app-wide [exactAlarmGrantRescheduleProvider] reschedules everything once
  /// the app resumes with the permission granted.
  Future<void> requestPermission() async {
    final service = ref.read(reminderNotificationServiceProvider);
    await service.openExactAlarmSettings();
    state = await service.canScheduleExactAlarms();
  }
}

/// Notices when exact alarms become allowed and then schedules every reminder
/// again. Reminders scheduled while the permission was missing stay inexact
/// (strong alarms fall back to an inexact alarm) until they are scheduled
/// again, and the user grants the permission in system settings, so the change
/// is checked whenever the app resumes.
///
/// The last seen value is also stored ([readLastKnown]/[writeLastKnown]), so a
/// permission granted while the app was closed is noticed on the next start.
class ExactAlarmGrantWatcher {
  ExactAlarmGrantWatcher({
    required Future<bool> Function() canScheduleExactAlarms,
    required Future<void> Function() rescheduleAll,
    Future<bool?> Function()? readLastKnown,
    Future<void> Function(bool allowed)? writeLastKnown,
  }) : _canScheduleExactAlarms = canScheduleExactAlarms,
       _rescheduleAll = rescheduleAll,
       _readLastKnown = readLastKnown,
       _writeLastKnown = writeLastKnown;

  final Future<bool> Function() _canScheduleExactAlarms;
  final Future<void> Function() _rescheduleAll;
  final Future<bool?> Function()? _readLastKnown;
  final Future<void> Function(bool allowed)? _writeLastKnown;
  bool? _lastKnown;
  bool _loadedLastKnown = false;

  /// Reads the permission and reschedules when it went from denied to
  /// allowed since the previous check. With nothing stored yet, the first
  /// check only records the starting state. Returns whether it rescheduled.
  Future<bool> check() async {
    if (!_loadedLastKnown) {
      _loadedLastKnown = true;
      _lastKnown ??= await _readLastKnown?.call();
    }
    final allowed = await _canScheduleExactAlarms();
    final wasAllowed = _lastKnown;
    _lastKnown = allowed;
    if (wasAllowed != allowed) await _writeLastKnown?.call(allowed);
    if (wasAllowed == false && allowed) {
      await _rescheduleAll();
      return true;
    }
    return false;
  }
}

const _exactAlarmLastKnownKey = 'reminders.exact_alarm_allowed_last_known';

final exactAlarmGrantRescheduleProvider = Provider<void>((ref) {
  final watcher = ExactAlarmGrantWatcher(
    canScheduleExactAlarms: () =>
        ref.read(reminderNotificationServiceProvider).canScheduleExactAlarms(),
    rescheduleAll: () => _rescheduleAllReminders(ref),
    readLastKnown: () async {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_exactAlarmLastKnownKey);
    },
    writeLastKnown: (allowed) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_exactAlarmLastKnownKey, allowed);
    },
  );

  Future<void> check() async {
    try {
      await watcher.check();
    } catch (error) {
      debugPrint('Exact alarm permission check failed: $error');
    }
  }

  final observer = _AppResumeObserver(() => unawaited(check()));
  WidgetsBinding.instance.addObserver(observer);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
  unawaited(check());
});

/// Notices when the device timezone changed (travel, or a manual change) and
/// then schedules every reminder again. Reminders are stored as absolute
/// instants, so after a zone change they would keep ringing at the old zone's
/// wall-clock time until scheduled again.
///
/// Like [ExactAlarmGrantWatcher], the last seen zone is stored, so a change
/// made while the app was closed is noticed on the next start.
class DeviceTimeZoneChangeWatcher {
  DeviceTimeZoneChangeWatcher({
    required Future<String?> Function() readCurrentZone,
    required Future<void> Function(String zone) onZoneChanged,
    Future<String?> Function()? readLastKnown,
    Future<void> Function(String zone)? writeLastKnown,
  }) : _readCurrentZone = readCurrentZone,
       _onZoneChanged = onZoneChanged,
       _readLastKnown = readLastKnown,
       _writeLastKnown = writeLastKnown;

  final Future<String?> Function() _readCurrentZone;
  final Future<void> Function(String zone) _onZoneChanged;
  final Future<String?> Function()? _readLastKnown;
  final Future<void> Function(String zone)? _writeLastKnown;
  String? _lastKnown;
  bool _loadedLastKnown = false;

  /// Reads the device zone and calls `onZoneChanged` when it differs from the
  /// previous check. With nothing stored yet, the first check only records
  /// the zone. Returns whether the zone changed.
  Future<bool> check() async {
    if (!_loadedLastKnown) {
      _loadedLastKnown = true;
      _lastKnown ??= await _readLastKnown?.call();
    }
    final zone = await _readCurrentZone();
    if (zone == null || zone.isEmpty) return false;
    final previous = _lastKnown;
    if (previous == zone) return false;
    _lastKnown = zone;
    await _writeLastKnown?.call(zone);
    if (previous == null) return false;
    await _onZoneChanged(zone);
    return true;
  }
}

const _deviceTimeZoneLastKnownKey = 'reminders.device_timezone_last_known';

final deviceTimeZoneRescheduleProvider = Provider<void>((ref) {
  final watcher = DeviceTimeZoneChangeWatcher(
    readCurrentZone: currentDeviceTimeZone,
    onZoneChanged: (zone) async {
      applyDeviceTimeZone(zone);
      await _rescheduleAllReminders(ref);
    },
    readLastKnown: () async {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_deviceTimeZoneLastKnownKey);
    },
    writeLastKnown: (zone) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_deviceTimeZoneLastKnownKey, zone);
    },
  );

  Future<void> check() async {
    try {
      await watcher.check();
    } catch (error) {
      debugPrint('Device timezone check failed: $error');
    }
  }

  final observer = _AppResumeObserver(() => unawaited(check()));
  WidgetsBinding.instance.addObserver(observer);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
  unawaited(check());
});

class _AppResumeObserver with WidgetsBindingObserver {
  _AppResumeObserver(this._onResumed);

  final VoidCallback _onResumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onResumed();
  }
}

final fullScreenIntentPermissionProvider =
    NotifierProvider<FullScreenIntentPermissionNotifier, bool>(
      FullScreenIntentPermissionNotifier.new,
    );

class FullScreenIntentPermissionNotifier extends Notifier<bool>
    with WidgetsBindingObserver {
  @override
  bool build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
    });
    Future.microtask(_init);
    return true;
  }

  Future<void> _init() async {
    final service = ref.read(reminderNotificationServiceProvider);
    state = await service.canUseFullScreenIntent();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkPermission();
    }
  }

  Future<void> requestPermission() async {
    final service = ref.read(reminderNotificationServiceProvider);
    await service.openFullScreenIntentSettings();
    state = await service.canUseFullScreenIntent();
  }

  Future<void> checkPermission() async {
    final service = ref.read(reminderNotificationServiceProvider);
    state = await service.canUseFullScreenIntent();
  }
}

final activeRemindersCountProvider = Provider<int>((ref) {
  final rules = ref.watch(allRemindersProvider).asData?.value ?? [];
  return rules.where((r) => r.isEnabled).length;
});

final todayRemindersCountProvider = Provider<int>((ref) {
  final rules = ref.watch(allRemindersProvider).asData?.value ?? [];
  final today = DateTime.now().weekday;
  return rules.where((r) {
    if (!r.isEnabled || r.deletedAt != null) return false;
    final daysStr = r.repeatDays ?? r.daysOfWeek;
    final days = decodeReminderDaysOfWeek(daysStr);
    return days.isEmpty || days.contains(today);
  }).length;
});

final prayerLinkedRemindersCountProvider = Provider<int>((ref) {
  final rules = ref.watch(allRemindersProvider).asData?.value ?? [];
  return rules.where((r) {
    if (!r.isEnabled || r.deletedAt != null) return false;
    final st = r.scheduleType;
    return st == ReminderScheduleType.beforePrayer.value ||
        st == ReminderScheduleType.afterPrayer.value ||
        st == ReminderScheduleType.beforePrayerStart.value ||
        st == ReminderScheduleType.afterPrayerStart.value ||
        st == ReminderScheduleType.beforePrayerEnd.value ||
        st == ReminderScheduleType.beforeJamaah.value ||
        st == ReminderScheduleType.afterJamaah.value ||
        st == 'before_prayer' ||
        st == 'after_prayer' ||
        st == 'before_prayer_start' ||
        st == 'after_prayer_start' ||
        st == 'before_prayer_end' ||
        st == 'before_jamaah' ||
        st == 'after_jamaah' ||
        r.targetType == ReminderTargetType.prayer.value;
  }).length;
});

final customRemindersCountProvider = Provider<int>((ref) {
  final rules = ref.watch(allRemindersProvider).asData?.value ?? [];
  return rules
      .where(
        (r) =>
            r.isEnabled &&
            r.deletedAt == null &&
            r.targetType == ReminderTargetType.custom.value,
      )
      .length;
});

enum RemindersFilter { all, core, prayer, azkar, amal, dua, custom, alarm }

final remindersFilterProvider =
    NotifierProvider<RemindersFilterNotifier, RemindersFilter>(
      RemindersFilterNotifier.new,
    );

class RemindersFilterNotifier extends Notifier<RemindersFilter> {
  @override
  RemindersFilter build() => RemindersFilter.all;

  void setFilter(RemindersFilter filter) {
    state = filter;
  }
}

final reminderCategoriesProvider = StreamProvider<List<ReminderCategory>>((
  ref,
) {
  final repo = ref.watch(reminderCategoryRepositoryProvider);
  return repo.watchReminderCategories();
});

final reminderCategoriesBootstrapProvider = FutureProvider<void>((ref) async {
  final repo = ref.watch(reminderCategoryRepositoryProvider);
  await repo.ensureDefaultReminderCategories();
});

final filteredRemindersProvider = Provider<List<ReminderRule>>((ref) {
  final all = ref.watch(allRemindersProvider).asData?.value ?? [];
  final filter = ref.watch(remindersFilterProvider);

  return all.where((rule) {
    if (!rule.isEnabled || rule.deletedAt != null) return false;

    switch (filter) {
      case RemindersFilter.all:
        return true;
      case RemindersFilter.core:
        return rule.isCore;
      case RemindersFilter.prayer:
        return rule.targetType == ReminderTargetType.prayer.value ||
            rule.scheduleType == ReminderScheduleType.beforePrayer.value ||
            rule.scheduleType == ReminderScheduleType.afterPrayer.value ||
            rule.scheduleType == ReminderScheduleType.beforePrayerStart.value ||
            rule.scheduleType == ReminderScheduleType.afterPrayerStart.value ||
            rule.scheduleType == ReminderScheduleType.beforePrayerEnd.value ||
            rule.scheduleType == ReminderScheduleType.beforeJamaah.value ||
            rule.scheduleType == ReminderScheduleType.afterJamaah.value;
      case RemindersFilter.azkar:
        final title = rule.title.toLowerCase();
        final titleKey = rule.titleKey ?? '';
        return titleKey == 'morningAzkarReminder' ||
            titleKey == 'eveningAzkarReminder' ||
            titleKey == 'core_reminder_morning_azkar' ||
            titleKey == 'core_reminder_evening_azkar' ||
            title.contains('azkar') ||
            title.contains('dhikr') ||
            title.contains('জিকর') ||
            title.contains('আজকার');
      case RemindersFilter.amal:
        return rule.targetType == ReminderTargetType.trackerItem.value;
      case RemindersFilter.dua:
        return rule.targetType == ReminderTargetType.duaEntry.value ||
            rule.title.toLowerCase().contains('dua') ||
            rule.title.contains('দোয়া') ||
            rule.title.contains('দুয়া');
      case RemindersFilter.custom:
        return rule.targetType == ReminderTargetType.custom.value;
      case RemindersFilter.alarm:
        final mode = deliveryModeFromValue(rule.deliveryMode);
        return mode.isStrong || mode.isFullScreen;
    }
  }).toList();
});

final suggestionPresetsProvider = Provider<List<ReminderPreset>>((ref) {
  final allRules = ref.watch(allRemindersProvider).asData?.value ?? [];
  return reminderPresets.where((preset) {
    final alreadyExists = allRules.any(
      (rule) =>
          rule.isEnabled &&
          rule.deletedAt == null &&
          (rule.targetId == preset.id || rule.titleKey == preset.titleKey),
    );
    return !alreadyExists;
  }).toList();
});

final smartSuggestionsProvider =
    FutureProvider.family<List<SmartSuggestion>, BuildContext>((
      ref,
      context,
    ) async {
      final engine = ref.watch(smartReminderEngineProvider);
      ref.watch(allRemindersProvider); // Re-run when rules change
      return engine.evaluateSuggestions(context);
    });

class ReminderOccurrence {
  const ReminderOccurrence({required this.rule, required this.scheduledTime});
  final ReminderRule rule;
  final DateTime scheduledTime;
}

final nextReminderProvider = FutureProvider<ReminderOccurrence?>((ref) async {
  final rules = ref.watch(allRemindersProvider).asData?.value ?? [];
  final activeRules = rules
      .where((r) => r.isEnabled && r.deletedAt == null)
      .toList();
  if (activeRules.isEmpty) return null;

  final settings = await ref.watch(prayerTimeSettingsProvider.future);
  final now = DateTime.now();
  final todayOnly = DateTime(now.year, now.month, now.day);
  final tomorrowOnly = AppDateUtils.addCalendarDays(todayOnly, 1);

  DailyPrayerTimes? todayTimes;
  DailyPrayerTimes? tomorrowTimes;
  DailyPrayerTimes? dayAfterTomorrowTimes;
  JamaahSettings? jamaah;

  if (settings.hasLocation) {
    todayTimes = calculatePrayerTimes(settings, todayOnly);
    tomorrowTimes = calculatePrayerTimes(settings, tomorrowOnly);
    dayAfterTomorrowTimes = calculatePrayerTimes(
      settings,
      AppDateUtils.addCalendarDays(todayOnly, 2),
    );
  }

  final hasJamaahRules = activeRules.any((r) {
    final st = r.scheduleType;
    return st == 'before_jamaah' ||
        st == 'after_jamaah' ||
        st == ReminderScheduleType.beforeJamaah.value ||
        st == ReminderScheduleType.afterJamaah.value;
  });

  if (hasJamaahRules) {
    jamaah = await ref.watch(jamaahSettingsProvider.future);
  }

  ReminderOccurrence? nextOccurence;

  for (final rule in activeRules) {
    final nextTime = calculateNextOccurrence(
      rule: rule,
      now: now,
      hasLocation: settings.hasLocation,
      todayTimes: todayTimes,
      tomorrowTimes: tomorrowTimes,
      dayAfterTomorrowTimes: dayAfterTomorrowTimes,
      jamaahSettings: jamaah,
    );

    if (nextTime != null) {
      if (nextOccurence == null ||
          nextTime.isBefore(nextOccurence.scheduledTime)) {
        nextOccurence = ReminderOccurrence(rule: rule, scheduledTime: nextTime);
      }
    }
  }

  return nextOccurence;
});

final todayReminderOccurrencesProvider =
    FutureProvider<TodayReminderOccurrencesResult>((ref) async {
      final rules = ref.watch(allRemindersProvider).asData?.value ?? [];
      final now = ref.watch(minuteTickerProvider);
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      final tomorrow = AppDateUtils.addCalendarDays(today, 1);
      final settings = await ref.watch(prayerTimeSettingsProvider.future);
      final eventRepo = ref.read(smartReminderEventRepositoryProvider);

      DailyPrayerTimes? yesterdayTimes;
      DailyPrayerTimes? todayTimes;
      DailyPrayerTimes? tomorrowTimes;
      if (settings.hasLocation) {
        yesterdayTimes = calculatePrayerTimes(settings, yesterday);
        todayTimes = calculatePrayerTimes(settings, today);
        tomorrowTimes = calculatePrayerTimes(settings, tomorrow);
      }

      final hasJamaahRules = rules.any((rule) {
        final type = rule.scheduleType;
        return type == ReminderScheduleType.beforeJamaah.value ||
            type == ReminderScheduleType.afterJamaah.value ||
            type == 'before_jamaah' ||
            type == 'after_jamaah';
      });
      final jamaah = hasJamaahRules
          ? await ref.watch(jamaahSettingsProvider.future)
          : null;
      final events = await eventRepo.getEventsForDateRange(
        startDate: today,
        endDate: today,
      );

      return resolveTodayReminderOccurrences(
        rules: rules,
        events: events,
        now: now,
        hasPrayerLocation: settings.hasLocation,
        yesterdayPrayerTimes: yesterdayTimes,
        todayPrayerTimes: todayTimes,
        tomorrowPrayerTimes: tomorrowTimes,
        jamaahSettings: jamaah,
      );
    });

final ruleNextOccurrenceProvider =
    FutureProvider.family<DateTime?, ReminderRule>((ref, rule) async {
      final settings = await ref.watch(prayerTimeSettingsProvider.future);
      final now = ref.watch(minuteTickerProvider);
      final todayOnly = DateTime(now.year, now.month, now.day);
      final tomorrowOnly = AppDateUtils.addCalendarDays(todayOnly, 1);

      DailyPrayerTimes? todayTimes;
      DailyPrayerTimes? tomorrowTimes;
      DailyPrayerTimes? dayAfterTomorrowTimes;
      JamaahSettings? jamaah;

      if (settings.hasLocation) {
        todayTimes = calculatePrayerTimes(settings, todayOnly);
        tomorrowTimes = calculatePrayerTimes(settings, tomorrowOnly);
        dayAfterTomorrowTimes = calculatePrayerTimes(
          settings,
          AppDateUtils.addCalendarDays(todayOnly, 2),
        );
      }

      final st = rule.scheduleType;
      final isJamaah =
          st == 'before_jamaah' ||
          st == 'after_jamaah' ||
          st == ReminderScheduleType.beforeJamaah.value ||
          st == ReminderScheduleType.afterJamaah.value;

      if (isJamaah) {
        jamaah = await ref.watch(jamaahSettingsProvider.future);
      }

      return calculateNextOccurrence(
        rule: rule,
        now: now,
        hasLocation: settings.hasLocation,
        todayTimes: todayTimes,
        tomorrowTimes: tomorrowTimes,
        dayAfterTomorrowTimes: dayAfterTomorrowTimes,
        jamaahSettings: jamaah,
      );
    });

DateTime? calculateNextOccurrence({
  required ReminderRule rule,
  required DateTime now,
  required bool hasLocation,
  required DailyPrayerTimes? todayTimes,
  required DailyPrayerTimes? tomorrowTimes,
  required JamaahSettings? jamaahSettings,
  // Tomorrow's Isha ends at the following day's Fajr.
  DailyPrayerTimes? dayAfterTomorrowTimes,
}) {
  // Handle fixed-time first
  final isFixedTime =
      rule.scheduleType == ReminderScheduleType.fixedTime.value ||
      rule.scheduleType == 'fixed_time';
  if (isFixedTime) {
    int? hr = rule.hour;
    int? min = rule.minute;
    if (hr == null && rule.fixedTimeMinutes != null) {
      hr = rule.fixedTimeMinutes! ~/ 60;
      min = rule.fixedTimeMinutes! % 60;
    }
    if (hr == null || min == null) return null;

    final daysStr = rule.repeatDays ?? rule.daysOfWeek;
    final days = decodeReminderDaysOfWeek(daysStr);
    var candidate = DateTime(now.year, now.month, now.day, hr, min);
    if (days.isEmpty) {
      if (!candidate.isAfter(now)) {
        candidate = AppDateUtils.addCalendarDays(candidate, 1);
      }
      return candidate;
    } else {
      for (var i = 0; i <= 7; i++) {
        final testDate = AppDateUtils.addCalendarDays(candidate, i);
        if (days.contains(testDate.weekday) && testDate.isAfter(now)) {
          return testDate;
        }
      }
    }
    return null;
  }

  // Handle prayer or jamaah relative
  if (!hasLocation) return null;

  final anchor = rule.prayerName ?? rule.anchorPrayer;
  if (anchor == null) return null;

  final offset = rule.offsetMinutes ?? rule.anchorOffset ?? 0;
  final scheduleType = rule.scheduleType;

  final isBefore =
      scheduleType == 'before_prayer_start' ||
      scheduleType == 'before_prayer_end' ||
      scheduleType == 'before_jamaah' ||
      scheduleType == 'before_prayer' ||
      scheduleType == ReminderScheduleType.beforePrayer.value ||
      scheduleType == ReminderScheduleType.beforePrayerStart.value ||
      scheduleType == ReminderScheduleType.beforePrayerEnd.value ||
      scheduleType == ReminderScheduleType.beforeJamaah.value;

  final isJamaah =
      scheduleType == 'before_jamaah' ||
      scheduleType == 'after_jamaah' ||
      scheduleType == ReminderScheduleType.beforeJamaah.value ||
      scheduleType == ReminderScheduleType.afterJamaah.value;

  final isPrayerEnd =
      scheduleType == 'before_prayer_end' ||
      scheduleType == ReminderScheduleType.beforePrayerEnd.value;

  DateTime? evaluateForDate(
    DailyPrayerTimes? times,
    DateTime date, {
    required DailyPrayerTimes? nextDayTimes,
  }) {
    if (times == null) return null;
    TimeOfDay? baseTime;
    var baseDate = date;
    var baseTimezone = times.timezone;

    if (isJamaah) {
      if (jamaahSettings == null) return null;
      baseTime = jamaahSettings.getEffectiveTime(date, anchor);
    } else if (isPrayerEnd) {
      final prayerEnd = resolvePrayerEndAnchor(
        prayerName: anchor,
        prayerDate: date,
        prayerTimes: times,
        nextDayPrayerTimes: nextDayTimes,
      );
      baseTime = prayerEnd?.time;
      if (prayerEnd != null) {
        baseDate = prayerEnd.date;
        if (!AppDateUtils.isSameDate(baseDate, date) && nextDayTimes != null) {
          baseTimezone = nextDayTimes.timezone;
        }
      }
    } else {
      switch (anchor) {
        case 'fajr':
          baseTime = times.fajr;
          break;
        case 'sunrise':
          baseTime = times.sunrise;
          break;
        case 'dhuhr':
          baseTime = times.dhuhr;
          break;
        case 'asr':
          baseTime = times.asr;
          break;
        case 'maghrib':
          baseTime = times.maghrib;
          break;
        case 'isha':
          baseTime = times.isha;
          break;
      }
    }

    if (baseTime == null) return null;
    final delta = isBefore ? -offset : offset;
    return prayerWallClockDateTime(
      date: baseDate,
      time: baseTime,
      timezone: baseTimezone,
      offsetMinutes: delta,
    );
  }

  final todayOnly = DateTime(now.year, now.month, now.day);
  final tomorrowOnly = AppDateUtils.addCalendarDays(todayOnly, 1);

  final todayCandidate = evaluateForDate(
    todayTimes,
    todayOnly,
    nextDayTimes: tomorrowTimes,
  );
  if (todayCandidate != null && todayCandidate.isAfter(now)) {
    return todayCandidate;
  }

  return evaluateForDate(
    tomorrowTimes,
    tomorrowOnly,
    nextDayTimes: dayAfterTomorrowTimes,
  );
}

/// Tops up the rolling prayer-reminder window whenever the calendar day
/// changes while the app is running or is brought back from the background
/// (the minute ticker refreshes on resume). [reminderStartupProvider] only
/// runs once per process, so without this a phone that keeps the app in
/// memory for a week would run out of scheduled prayer reminders.
/// `scheduleIfNeeded` is guarded to once per day, so this is cheap.
final prayerReminderWindowAutoRefreshProvider = Provider<void>((ref) {
  ref.listen<DateTime>(
    minuteTickerProvider.select(
      (now) => DateTime(now.year, now.month, now.day),
    ),
    (previous, next) {
      if (previous == null || previous == next) return;
      unawaited(_refreshPrayerReminderWindow(ref));
    },
  );
});

Future<void> _refreshPrayerReminderWindow(Ref ref) async {
  try {
    final settings = await ref.read(prayerTimeSettingsProvider.future);
    if (!settings.hasLocation) return;
    final rules = await ref
        .read(reminderRepositoryProvider)
        .getPrayerRelativeRules();
    if (rules.isEmpty) return;
    await ref
        .read(prayerNotificationSchedulerProvider)
        .scheduleIfNeeded(settings: settings, prayerRelativeRules: rules);
  } catch (error, stackTrace) {
    debugPrint('Prayer reminder window auto-refresh failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

/// Moves core reminders that still have the old defaults (Dhuhr 14:00,
/// Maghrib +10) to the new ones once, and cancels what was scheduled for the
/// old values. Returns true when a rule changed, so the prayer window is
/// rebuilt.
Future<bool> _migrateLegacyCoreReminderDefaults(
  ReminderRepository repository,
  ReminderNotificationService service,
) async {
  try {
    final previous = await repository.migrateLegacyCoreReminderDefaults();
    for (final rule in previous) {
      if (rule.scheduleType == ReminderScheduleType.fixedTime.value) {
        await service.cancelReminder(rule);
      }
    }
    return previous.isNotEmpty;
  } catch (error, stackTrace) {
    debugPrint('Core reminder defaults migration failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    return false;
  }
}

final reminderStartupProvider = FutureProvider<void>((ref) async {
  final reminderRepository = ref.read(reminderRepositoryProvider);

  // 1. Check if we already have remote rules to avoid seeding/reconciling after restore
  final hasRemoteRules = await reminderRepository.hasRemoteReminderRules();

  // 2. verify core reminders
  final service = ref.read(reminderNotificationServiceProvider);
  await service.initialize();
  await service.processPendingNotificationResponses();

  var didChange = false;
  if (!hasRemoteRules) {
    didChange = await service.verifyCoreReminders(reminderRepository);
  }
  didChange =
      await _migrateLegacyCoreReminderDefaults(reminderRepository, service) ||
      didChange;
  await _repairDuplicateReminderRulesOnStartup(ref);
  // Jamaat first: a prayer with a jamaat time (set on an older version or
  // on another phone) gets its core reminder before the jamaat.
  try {
    didChange =
        await ref.read(jamaahCoreRemindersProvider).followAll() || didChange;
  } catch (error) {
    debugPrint('Core reminders could not follow the jamaat times: $error');
  }
  // Once: core prayer reminders by ভাই/বোন, evening azkar before Maghrib.
  try {
    didChange =
        await ref.read(jamaahCoreRemindersProvider).applyDefaultsV3Once() ||
        didChange;
  } catch (error) {
    debugPrint('Core reminder defaults v3 failed: $error');
  }
  // A sister's excused days: mark the days, turn off after 10 days.
  try {
    await ref.read(excusedPeriodServiceProvider).syncDays();
  } catch (error) {
    debugPrint('Excused days sync failed: $error');
  }

  // 3. load active reminders
  final rules = await reminderRepository.watchEnabledRules().first;
  final needsBeepChannelMigration = await service.needsBeepChannelMigrationV5();
  final needsDefaultSoundMigration = await service
      .needsDefaultSoundChannelMigrationV6();

  // 3. schedule fixed-time reminders
  if (needsBeepChannelMigration || needsDefaultSoundMigration) {
    await service.cancelFixedTimeNotificationsForBeepChannelMigration(rules);
  }
  await service.rescheduleAllActiveReminders(rules);

  // 4. trigger/reschedule prayer-linked reminder window if prayer settings have location
  final settings = await ref.watch(prayerTimeSettingsProvider.future);
  List<ReminderRule> prayerRelativeRules = const [];
  PrayerWindowScheduleResult? prayerWindowResult;
  if (settings.hasLocation) {
    prayerRelativeRules = await reminderRepository.getPrayerRelativeRules();
    if (prayerRelativeRules.isNotEmpty) {
      final scheduler = ref.read(prayerNotificationSchedulerProvider);
      try {
        prayerWindowResult = await scheduler.scheduleIfNeeded(
          settings: settings,
          prayerRelativeRules: prayerRelativeRules,
          force:
              didChange ||
              needsBeepChannelMigration ||
              needsDefaultSoundMigration,
        );
      } catch (error, stackTrace) {
        debugPrint(
          'Prayer reminder window scheduling failed during startup: $error',
        );
        debugPrintStack(stackTrace: stackTrace);
      }
    }
  }

  // 5. Mark migrations done
  if (needsBeepChannelMigration) {
    if (shouldMarkBeepChannelMigrationV5Done(
      needsBeepChannelMigration: needsBeepChannelMigration,
      hasPrayerLocation: settings.hasLocation,
      hasEnabledPrayerRelativeRules: prayerRelativeRules.isNotEmpty,
      prayerWindowResult: prayerWindowResult,
    )) {
      await service.markBeepChannelMigrationV5Done();
    } else {
      debugPrint(
        'Reminder beep channel v5 migration remains pending because the '
        'prayer-relative seven-day window is incomplete. The migration will '
        'retry on next startup.',
      );
    }
  }

  if (needsDefaultSoundMigration) {
    if (shouldMarkDefaultSoundChannelMigrationV6Done(
      needsDefaultSoundMigration: needsDefaultSoundMigration,
      hasPrayerLocation: settings.hasLocation,
      hasEnabledPrayerRelativeRules: prayerRelativeRules.isNotEmpty,
      prayerWindowResult: prayerWindowResult,
    )) {
      await service.markDefaultSoundChannelMigrationV6Done();
    } else {
      debugPrint(
        'Reminder default sound channel v6 migration remains pending because the '
        'prayer-relative seven-day window is incomplete. The migration will '
        'retry on next startup.',
      );
    }
  }
});

bool shouldMarkBeepChannelMigrationV5Done({
  required bool needsBeepChannelMigration,
  required bool hasPrayerLocation,
  required bool hasEnabledPrayerRelativeRules,
  required PrayerWindowScheduleResult? prayerWindowResult,
}) {
  if (!needsBeepChannelMigration) return false;
  if (!hasPrayerLocation || !hasEnabledPrayerRelativeRules) return true;
  return prayerWindowResult?.isComplete ?? false;
}

bool shouldMarkBeepChannelMigrationV6Done({
  required bool needsDefaultSoundMigration,
  required bool hasPrayerLocation,
  required bool hasEnabledPrayerRelativeRules,
  required PrayerWindowScheduleResult? prayerWindowResult,
}) {
  return shouldMarkDefaultSoundChannelMigrationV6Done(
    needsDefaultSoundMigration: needsDefaultSoundMigration,
    hasPrayerLocation: hasPrayerLocation,
    hasEnabledPrayerRelativeRules: hasEnabledPrayerRelativeRules,
    prayerWindowResult: prayerWindowResult,
  );
}

bool shouldMarkDefaultSoundChannelMigrationV6Done({
  required bool needsDefaultSoundMigration,
  required bool hasPrayerLocation,
  required bool hasEnabledPrayerRelativeRules,
  required PrayerWindowScheduleResult? prayerWindowResult,
}) {
  if (!needsDefaultSoundMigration) return false;
  if (!hasPrayerLocation || !hasEnabledPrayerRelativeRules) return true;
  return prayerWindowResult?.isComplete ?? false;
}

Future<void> _repairDuplicateReminderRulesOnStartup(Ref ref) async {
  final repository = ref.read(reminderRepositoryProvider);
  final duplicateGroups = await repository.getActiveDuplicateRuleGroups();
  if (duplicateGroups.isEmpty) return;

  final notificationService = ref.read(reminderNotificationServiceProvider);
  final prayerScheduler = ref.read(prayerNotificationSchedulerProvider);

  for (final group in duplicateGroups) {
    for (final duplicate in group.duplicates) {
      try {
        if (_isPrayerRelativeReminderRule(duplicate)) {
          await prayerScheduler.cancelPrayerRelativeRuleForDays(duplicate);
        } else {
          await notificationService.cancelReminder(duplicate);
        }
      } catch (e) {
        debugPrint(
          'Error cancelling duplicate reminder ${duplicate.id} during repair: $e',
        );
      }
    }
  }

  final fixedCount = await repository.repairDuplicateReminderRules();
  if (fixedCount > 0) {
    debugPrint('Reminder startup repair disabled $fixedCount duplicate rules.');
  }
}

final reminderReconciliationProvider = Provider<ReminderReconciliationService>((
  ref,
) {
  return ReminderReconciliationService(ref);
});

class ReminderReconciliationService {
  ReminderReconciliationService(
    this._ref, {
    this.cancelPrayerRelativeRuleForDaysOverride,
    this.rescheduleAllPrayerLinkedOverride,
    this.getPrayerTimeSettingsOverride,
  });

  final Ref _ref;
  final Future<void> Function(ReminderRule rule)?
  cancelPrayerRelativeRuleForDaysOverride;
  final Future<void> Function({
    required PrayerTimeSettings settings,
    required List<ReminderRule> prayerRelativeRules,
  })?
  rescheduleAllPrayerLinkedOverride;
  final Future<PrayerTimeSettings> Function()? getPrayerTimeSettingsOverride;

  Future<void> reconcileScheduledRemindersAfterDataChange() async {
    // 1. Repair duplicates first.
    await _repairDuplicateReminderRulesOnStartup(_ref);

    final repository = _ref.read(reminderRepositoryProvider);
    final notificationService = _ref.read(reminderNotificationServiceProvider);
    final prayerScheduler = _ref.read(prayerNotificationSchedulerProvider);

    // 2. Load all rules for reconciliation.
    final allRules = await repository.getAllRulesForAlarmReconciliation();

    final staleRules = <ReminderRule>[];
    final activeFixedTimeRules = <ReminderRule>[];
    final activePrayerRelativeRules = <ReminderRule>[];

    for (final rule in allRules) {
      if (!rule.isEnabled || rule.deletedAt != null) {
        staleRules.add(rule);
      } else if (rule.scheduleType == ReminderScheduleType.fixedTime.value) {
        activeFixedTimeRules.add(rule);
      } else if (_isPrayerRelativeReminderRule(rule)) {
        activePrayerRelativeRules.add(rule);
      }
    }

    // 3. Process stale rules: cancel all scheduled alarms/windows and do not reschedule.
    for (final rule in staleRules) {
      if (rule.scheduleType == ReminderScheduleType.fixedTime.value) {
        await notificationService.cancelReminder(rule);
      } else if (_isPrayerRelativeReminderRule(rule)) {
        if (cancelPrayerRelativeRuleForDaysOverride != null) {
          await cancelPrayerRelativeRuleForDaysOverride!(rule);
        } else {
          await prayerScheduler.cancelPrayerRelativeRuleForDays(rule);
        }
      }
    }

    // 4. Process active fixed-time rules: cancel existing and reschedule once.
    for (final rule in activeFixedTimeRules) {
      await notificationService.cancelReminder(rule);
      await notificationService.scheduleReminder(rule);
    }

    // 5. Process active prayer-relative rules: cancel existing and reschedule via prayer path.
    for (final rule in activePrayerRelativeRules) {
      if (cancelPrayerRelativeRuleForDaysOverride != null) {
        await cancelPrayerRelativeRuleForDaysOverride!(rule);
      } else {
        await prayerScheduler.cancelPrayerRelativeRuleForDays(rule);
      }
    }

    if (activePrayerRelativeRules.isNotEmpty) {
      try {
        final settings = getPrayerTimeSettingsOverride != null
            ? await getPrayerTimeSettingsOverride!()
            : await _ref.read(prayerTimeSettingsProvider.future);
        if (settings.hasLocation) {
          if (rescheduleAllPrayerLinkedOverride != null) {
            await rescheduleAllPrayerLinkedOverride!(
              settings: settings,
              prayerRelativeRules: activePrayerRelativeRules,
            );
          } else {
            await prayerScheduler.rescheduleAllPrayerLinked(
              settings: settings,
              prayerRelativeRules: activePrayerRelativeRules,
            );
          }
        } else {
          debugPrint(
            'ReminderReconciliationService: Missing location, skipping prayer-relative reschedule.',
          );
        }
      } catch (e, st) {
        debugPrint(
          'ReminderReconciliationService: Error getting prayer settings: $e\n$st',
        );
      }
    }
  }
}

bool _isPrayerRelativeReminderRule(ReminderRule rule) {
  final st = rule.scheduleType;
  return st == ReminderScheduleType.beforePrayer.value ||
      st == ReminderScheduleType.afterPrayer.value ||
      st == ReminderScheduleType.beforePrayerStart.value ||
      st == ReminderScheduleType.afterPrayerStart.value ||
      st == ReminderScheduleType.beforePrayerEnd.value ||
      st == ReminderScheduleType.beforeJamaah.value ||
      st == ReminderScheduleType.afterJamaah.value;
}

final localeReminderRescheduleProvider = Provider<void>((ref) {
  ref.listen<Locale?>(localeControllerProvider, (previous, next) {
    if (previous == next) return;
    unawaited(_rescheduleNotificationsAfterLocaleChange(ref));
  });
});

Future<void> _rescheduleNotificationsAfterLocaleChange(Ref ref) =>
    _rescheduleAllReminders(ref);

/// Schedules every enabled fixed-time reminder and the prayer-linked window
/// again, e.g. after a locale change or once exact alarms become allowed.
Future<void> _rescheduleAllReminders(Ref ref) async {
  try {
    final service = ref.read(reminderNotificationServiceProvider);
    await service.refreshNotificationButtonTexts();
    final rules = await ref
        .read(reminderRepositoryProvider)
        .watchEnabledRules()
        .first;
    await service.rescheduleAllActiveReminders(rules);

    final settings = await ref.read(prayerTimeSettingsProvider.future);
    if (settings.hasLocation) {
      final scheduler = ref.read(prayerNotificationSchedulerProvider);
      final prayerRelativeRules = await ref
          .read(reminderRepositoryProvider)
          .getPrayerRelativeRules();
      await scheduler.rescheduleAllPrayerLinked(
        settings: settings,
        prayerRelativeRules: prayerRelativeRules,
      );
    }
  } catch (e) {
    debugPrint('Error rescheduling reminders: $e');
  }
}
