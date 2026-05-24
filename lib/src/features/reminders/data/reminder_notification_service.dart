import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:drift/drift.dart' as drift;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import 'reminder_repository.dart';

final reminderNotificationServiceProvider =
    Provider<ReminderNotificationService>((ref) {
      return ReminderNotificationService(
        database: ref.watch(appDatabaseProvider),
      );
    });

final coreRemindersVerificationProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  final db = ref.read(appDatabaseProvider);
  final service = ref.read(reminderNotificationServiceProvider);
  await service.verifyCoreReminders(db);
});

class ReminderNotificationService {
  ReminderNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    AppDatabase? database,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _database = database;

  final FlutterLocalNotificationsPlugin _plugin;
  final AppDatabase? _database;
  bool _initialized = false;

  static final ValueNotifier<String?> activeAlarmRuleIdNotifier =
      ValueNotifier<String?>(null);

  static const String channelSoft = 'iam_soft_reminders';
  static const String channelGentle = 'iam_gentle_beep';
  static const String channelAlarm = 'iam_alarm_critical';
  static const String channelPrayerAlerts = 'iam_prayer_alerts';
  static const String channelAzkar = 'iam_azkar';
  static const String channelJamaah = 'iam_jamaah';

  Future<void> initialize() async {
    if (_initialized) return;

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
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        final payload = response.payload;
        if (payload != null && payload.startsWith('reminder:')) {
          final parts = payload.split(':');
          if (parts.length >= 2) {
            final ruleId = parts[1];
            if (response.actionId == 'dismiss') {
              activeAlarmRuleIdNotifier.value = null;
              final db = _database;
              if (db != null) {
                final rule = await (db.select(
                  db.reminderRules,
                )..where((r) => r.id.equals(ruleId))).getSingleOrNull();
                if (rule != null) {
                  await dismissReminder(rule);
                }
              }
            } else if (response.actionId == 'snooze') {
              activeAlarmRuleIdNotifier.value = null;
              final db = _database;
              if (db != null) {
                final rule = await (db.select(
                  db.reminderRules,
                )..where((r) => r.id.equals(ruleId))).getSingleOrNull();
                if (rule != null) {
                  await snoozeReminder(rule);
                }
              }
            } else {
              final db = _database;
              if (db != null) {
                final rule = await (db.select(
                  db.reminderRules,
                )..where((r) => r.id.equals(ruleId))).getSingleOrNull();
                if (rule != null &&
                    rule.deliveryMode == DeliveryMode.strongAlarm.value) {
                  activeAlarmRuleIdNotifier.value = ruleId;
                }
              }
            }
          }
        }
      },
    );

    try {
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails != null && launchDetails.didNotificationLaunchApp) {
        final payload = launchDetails.notificationResponse?.payload;
        if (payload != null && payload.startsWith('reminder:')) {
          final parts = payload.split(':');
          if (parts.length >= 2) {
            final ruleId = parts[1];
            final db = _database;
            if (db != null) {
              final rule = await (db.select(
                db.reminderRules,
              )..where((r) => r.id.equals(ruleId))).getSingleOrNull();
              if (rule != null &&
                  rule.deliveryMode == DeliveryMode.strongAlarm.value) {
                activeAlarmRuleIdNotifier.value = ruleId;
              }
            }
          }
        }
      }
    } catch (_) {}

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelSoft,
          'Soft Reminders',
          description: 'Silent notifications without sound or vibration',
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
        ),
      );

      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelGentle,
          'Gentle Reminders',
          description: 'Standard gentle notification alerts',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelPrayerAlerts,
          'Prayer Alerts',
          description: 'Alerts when it is time for prayer',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelAlarm,
          'Critical Alarms',
          description: 'Loud alarms that demand attention',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelAzkar,
          'Azkar Reminders',
          description: 'Reminders for morning and evening azkar/dhikr',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelJamaah,
          'Jamaah Alerts',
          description: 'Alerts for jamaah congregation prayer times',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );
    }

    _initialized = true;
  }

  Future<bool> requestExactAlarmPermission() async {
    await initialize();
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await androidPlugin?.requestExactAlarmsPermission();
    return granted ?? true;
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
    return true;
  }

  Future<bool> checkExactAlarmPermission() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      final enabled = await androidPlugin.canScheduleExactNotifications();
      return enabled ?? false;
    }
    return true;
  }

  static String getChannelId({
    required String deliveryMode,
    required String targetType,
    required String targetId,
    required String? scheduleType,
    required String? categoryId,
  }) {
    if (deliveryMode == DeliveryMode.strongAlarm.value) {
      return channelAlarm;
    }
    if (deliveryMode == DeliveryMode.silentNotification.value) {
      return channelSoft;
    }

    if (scheduleType == ReminderScheduleType.beforeJamaah.value ||
        scheduleType == ReminderScheduleType.afterJamaah.value ||
        targetId.toLowerCase().contains('jamaah') ||
        (categoryId != null && categoryId.toLowerCase().contains('jamaah'))) {
      return channelJamaah;
    }

    if (targetId.toLowerCase().contains('azkar') ||
        targetId.toLowerCase().contains('dhikr') ||
        (categoryId != null &&
            (categoryId.toLowerCase().contains('azkar') ||
                categoryId.toLowerCase().contains('dhikr')))) {
      return channelAzkar;
    }

    if (targetType == ReminderTargetType.prayer.value ||
        scheduleType == ReminderScheduleType.beforePrayerStart.value ||
        scheduleType == ReminderScheduleType.afterPrayerStart.value ||
        scheduleType == ReminderScheduleType.beforePrayerEnd.value ||
        scheduleType == ReminderScheduleType.beforePrayer.value ||
        scheduleType == ReminderScheduleType.afterPrayer.value) {
      return channelPrayerAlerts;
    }

    return channelGentle;
  }

  AndroidNotificationDetails detailsForMode({
    required String deliveryMode,
    required String targetType,
    required String targetId,
    required String? scheduleType,
    required String? categoryId,
    required AppLocalizations l10n,
  }) {
    final channelId = getChannelId(
      deliveryMode: deliveryMode,
      targetType: targetType,
      targetId: targetId,
      scheduleType: scheduleType,
      categoryId: categoryId,
    );

    final importance = deliveryMode == DeliveryMode.silentNotification.value
        ? Importance.low
        : (deliveryMode == DeliveryMode.strongAlarm.value
              ? Importance.max
              : Importance.high);

    final priority = deliveryMode == DeliveryMode.silentNotification.value
        ? Priority.low
        : (deliveryMode == DeliveryMode.strongAlarm.value
              ? Priority.max
              : Priority.high);

    final playSound = deliveryMode != DeliveryMode.silentNotification.value;
    final enableVibration =
        deliveryMode != DeliveryMode.silentNotification.value;

    final actions = deliveryMode == DeliveryMode.strongAlarm.value
        ? [
            AndroidNotificationAction(
              'dismiss',
              l10n.dismissAction,
              showsUserInterface: true,
            ),
            AndroidNotificationAction(
              'snooze',
              l10n.snoozeAction,
              showsUserInterface: true,
            ),
          ]
        : null;

    return AndroidNotificationDetails(
      channelId,
      _channelNameForId(channelId),
      channelDescription: _channelDescForId(channelId),
      importance: importance,
      priority: priority,
      playSound: playSound,
      enableVibration: enableVibration,
      fullScreenIntent: deliveryMode == DeliveryMode.strongAlarm.value,
      vibrationPattern: deliveryMode == DeliveryMode.silentNotification.value
          ? Int64List(0)
          : null,
      actions: actions,
    );
  }

  static String _channelNameForId(String id) {
    return switch (id) {
      channelSoft => 'Soft Reminders',
      channelGentle => 'Gentle Reminders',
      channelPrayerAlerts => 'Prayer Alerts',
      channelAlarm => 'Critical Alarms',
      channelAzkar => 'Azkar Reminders',
      channelJamaah => 'Jamaah Alerts',
      _ => 'Gentle Reminders',
    };
  }

  static String _channelDescForId(String id) {
    return switch (id) {
      channelSoft => 'Silent notifications without sound or vibration',
      channelGentle => 'Standard gentle notification alerts',
      channelPrayerAlerts => 'Alerts when it is time for prayer',
      channelAlarm => 'Loud alarms that demand attention',
      channelAzkar => 'Reminders for morning and evening azkar/dhikr',
      channelJamaah => 'Alerts for jamaah congregation prayer times',
      _ => 'Standard notification alerts',
    };
  }

  Future<void> scheduleReminder(ReminderRule rule) async {
    await initialize();
    await cancelReminder(rule);

    if (!rule.isEnabled) return;
    if (rule.scheduleType != ReminderScheduleType.fixedTime.value) return;

    final hour =
        rule.hour ??
        (rule.fixedTimeMinutes != null ? rule.fixedTimeMinutes! ~/ 60 : 0);
    final minute =
        rule.minute ??
        (rule.fixedTimeMinutes != null ? rule.fixedTimeMinutes! % 60 : 0);

    final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);
    if (days.isEmpty) {
      await _scheduleDaily(rule, hour, minute);
      return;
    }

    for (final weekday in days) {
      await _scheduleWeekly(rule, weekday, hour, minute);
    }
  }

  Future<void> cancelReminder(ReminderRule rule) async {
    await initialize();
    final baseId = _notificationIdFor(rule.id);
    await _plugin.cancel(id: baseId);
    await _plugin.cancel(id: baseId + 999); // Cancel snooze
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      await _plugin.cancel(id: baseId + weekday);
    }
  }

  int getSnoozeIdFor(String ruleId) => _notificationIdFor(ruleId) + 999;

  Future<void> cancelNotificationById(int id) async {
    await initialize();
    await _plugin.cancel(id: id);
  }

  int _prayerRelativeRuleNotificationId(String ruleId, String dateStr) {
    final key = 'prel:$ruleId:$dateStr';
    final hash = key.codeUnits.fold<int>(
      0,
      (v, c) => (v * 31 + c) & 0x7fffffff,
    );
    return hash == 0 ? 999 : hash;
  }

  String _prayerNotifDateStr(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> dismissReminder(ReminderRule rule) async {
    await initialize();
    final isPrayer = rule.scheduleType != ReminderScheduleType.fixedTime.value;
    if (isPrayer) {
      final dateStr = _prayerNotifDateStr(DateTime.now());
      final notifId = _prayerRelativeRuleNotificationId(rule.id, dateStr);
      await _plugin.cancel(id: notifId);
      await _plugin.cancel(id: getSnoozeIdFor(rule.id));
    } else {
      final baseId = _notificationIdFor(rule.id);
      await _plugin.cancel(id: baseId);
      await _plugin.cancel(id: baseId + 999);
      for (
        var weekday = DateTime.monday;
        weekday <= DateTime.sunday;
        weekday++
      ) {
        await _plugin.cancel(id: baseId + weekday);
      }
      await scheduleReminder(rule);
    }
  }

  Future<void> snoozeReminder(ReminderRule rule) async {
    await initialize();
    int minutes = 5; // Default 5 minutes
    if (rule.snoozePolicy == 'ten_minutes') {
      minutes = 10;
    } else if (rule.snoozePolicy == 'five_minutes') {
      minutes = 5;
    }
    final snoozeTime = DateTime.now().add(Duration(minutes: minutes));
    await scheduleSnooze(rule, snoozeTime);
  }

  Future<void> scheduleSnooze(ReminderRule rule, DateTime time) async {
    await initialize();
    final baseId = _notificationIdFor(rule.id);
    final snoozeId = baseId + 999;
    final hasExact = await checkExactAlarmPermission();
    final mode = hasExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final resolved = await resolveTitleAndBody(rule);
    final l10n = await loadL10n();
    final titleText = '[${l10n.snoozeAction}] ${resolved.$1}';
    final bodyText = resolved.$2;

    await _plugin.zonedSchedule(
      id: snoozeId,
      title: titleText,
      body: bodyText,
      scheduledDate: tz.TZDateTime.from(time, tz.local),
      notificationDetails: NotificationDetails(
        android: detailsForMode(
          deliveryMode: rule.deliveryMode,
          targetType: rule.targetType,
          targetId: rule.targetId,
          scheduleType: rule.scheduleType,
          categoryId: rule.categoryId,
          l10n: l10n,
        ),
      ),
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
      payload: _payloadFor(rule),
    );
  }

  Future<void> _scheduleDaily(ReminderRule rule, int hour, int minute) async {
    final hasExact = await checkExactAlarmPermission();
    final mode = hasExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final resolved = await resolveTitleAndBody(rule);
    final titleText = resolved.$1;
    final bodyText = resolved.$2;
    final l10n = await loadL10n();

    return _plugin.zonedSchedule(
      id: _notificationIdFor(rule.id),
      title: titleText,
      body: bodyText,
      scheduledDate: _nextTime(hour, minute),
      notificationDetails: NotificationDetails(
        android: detailsForMode(
          deliveryMode: rule.deliveryMode,
          targetType: rule.targetType,
          targetId: rule.targetId,
          scheduleType: rule.scheduleType,
          categoryId: rule.categoryId,
          l10n: l10n,
        ),
      ),
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: _payloadFor(rule),
    );
  }

  Future<void> _scheduleWeekly(
    ReminderRule rule,
    int weekday,
    int hour,
    int minute,
  ) async {
    final hasExact = await checkExactAlarmPermission();
    final mode = hasExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final resolved = await resolveTitleAndBody(rule);
    final titleText = resolved.$1;
    final bodyText = resolved.$2;
    final l10n = await loadL10n();

    return _plugin.zonedSchedule(
      id: _notificationIdFor(rule.id) + weekday,
      title: titleText,
      body: bodyText,
      scheduledDate: _nextWeekdayTime(weekday, hour, minute),
      notificationDetails: NotificationDetails(
        android: detailsForMode(
          deliveryMode: rule.deliveryMode,
          targetType: rule.targetType,
          targetId: rule.targetId,
          scheduleType: rule.scheduleType,
          categoryId: rule.categoryId,
          l10n: l10n,
        ),
      ),
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: _payloadFor(rule),
    );
  }

  Future<void> rescheduleAll(List<ReminderRule> activeRules) async {
    for (final rule in activeRules) {
      if (rule.scheduleType == ReminderScheduleType.fixedTime.value) {
        await scheduleReminder(rule);
      }
    }
  }

  Future<void> rescheduleAllActiveReminders(
    List<ReminderRule> activeRules,
  ) async {
    await rescheduleAll(activeRules);
  }

  Future<bool> verifyCoreReminders(AppDatabase database) async {
    final now = DateTime.now();

    final coreDefs = [
      _CoreDef(
        id: 'core_prayer_fajr',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'fajr',
        title: 'Fajr Prayer',
        titleKey: 'core_reminder_fajr',
        scheduleType: 'after_prayer_start',
        prayerName: 'fajr',
        offsetMinutes: 30,
        deliveryMode: DeliveryMode.gentleBeep.value,
      ),
      _CoreDef(
        id: 'core_prayer_dhuhr',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'dhuhr',
        title: 'Dhuhr Prayer',
        titleKey: 'core_reminder_dhuhr',
        scheduleType: 'fixed_time',
        fixedTimeMinutes: 14 * 60,
        hour: 14,
        minute: 0,
        deliveryMode: DeliveryMode.gentleBeep.value,
      ),
      _CoreDef(
        id: 'core_prayer_asr',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'asr',
        title: 'Asr Prayer',
        titleKey: 'core_reminder_asr',
        scheduleType: 'after_prayer_start',
        prayerName: 'asr',
        offsetMinutes: 30,
        deliveryMode: DeliveryMode.gentleBeep.value,
      ),
      _CoreDef(
        id: 'core_prayer_maghrib',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'maghrib',
        title: 'Maghrib Prayer',
        titleKey: 'core_reminder_maghrib',
        scheduleType: 'after_prayer_start',
        prayerName: 'maghrib',
        offsetMinutes: 10,
        deliveryMode: DeliveryMode.gentleBeep.value,
      ),
      _CoreDef(
        id: 'core_prayer_isha',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'isha',
        title: 'Isha Prayer',
        titleKey: 'core_reminder_isha',
        scheduleType: 'after_prayer_start',
        prayerName: 'isha',
        offsetMinutes: 30,
        deliveryMode: DeliveryMode.gentleBeep.value,
      ),
      _CoreDef(
        id: 'core_azkar_morning',
        targetType: ReminderTargetType.custom.value,
        targetId: 'morning_azkar',
        title: 'Morning Azkar',
        titleKey: 'core_reminder_morning_azkar',
        scheduleType: 'before_prayer_start',
        prayerName: 'sunrise',
        offsetMinutes: 30,
        deliveryMode: DeliveryMode.silentNotification.value,
      ),
      _CoreDef(
        id: 'core_azkar_evening',
        targetType: ReminderTargetType.custom.value,
        targetId: 'evening_azkar',
        title: 'Evening Dhikr',
        titleKey: 'core_reminder_evening_azkar',
        scheduleType: 'after_prayer_start',
        prayerName: 'maghrib',
        offsetMinutes: 30,
        deliveryMode: DeliveryMode.silentNotification.value,
      ),
      _CoreDef(
        id: 'core_night_amal',
        targetType: ReminderTargetType.custom.value,
        targetId: 'night_amal',
        title: 'Night Amal Tracker',
        titleKey: 'core_reminder_night_amal',
        scheduleType: 'fixed_time',
        fixedTimeMinutes: 22 * 60,
        hour: 22,
        minute: 0,
        deliveryMode: DeliveryMode.silentNotification.value,
      ),
    ];

    var changed = false;

    await database.transaction(() async {
      for (final C in coreDefs) {
        final existingById = await (database.select(
          database.reminderRules,
        )..where((r) => r.id.equals(C.id))).getSingleOrNull();

        final existingByTarget =
            await (database.select(database.reminderRules)..where(
                  (r) =>
                      r.targetType.equals(C.targetType) &
                      r.targetId.equals(C.targetId) &
                      r.id.equals(C.id).not(),
                ))
                .getSingleOrNull();

        // 1. Core reminder completely missing from DB
        if (existingById == null && existingByTarget == null) {
          await database
              .into(database.reminderRules)
              .insert(
                ReminderRulesCompanion.insert(
                  id: C.id,
                  targetType: C.targetType,
                  targetId: C.targetId,
                  title: C.title,
                  titleKey: drift.Value(C.titleKey),
                  scheduleType: drift.Value(C.scheduleType),
                  hour: drift.Value(C.hour),
                  minute: drift.Value(C.minute),
                  fixedTimeMinutes: drift.Value(C.fixedTimeMinutes),
                  prayerName: drift.Value(C.prayerName),
                  offsetMinutes: drift.Value(C.offsetMinutes),
                  anchorPrayer: drift.Value(C.prayerName),
                  anchorOffset: drift.Value(C.offsetMinutes),
                  isCore: const drift.Value(true),
                  canDisable: const drift.Value(false),
                  isEnabled: const drift.Value(true),
                  deliveryMode: drift.Value(C.deliveryMode),
                  createdAt: now,
                  updatedAt: now,
                ),
              );
          changed = true;
          continue;
        }

        // 2. Conflict handling for target duplicate entries with mismatched primary keys.
        // A conflict occurs when a row exists with the correct targetType + targetId but a different ID.
        // To resolve this in SQLite/Drift under the UNIQUE index constraint:
        // - We run this within a single database.transaction() to ensure atomicity.
        // - We extract and copy 100% of the user's customizations (custom times, note, category, tone, etc.) and the original createdAt timestamp.
        // - We delete the duplicate row to clear the unique target index constraint.
        // - In the same atomic transaction, we immediately insert/update the primary core ID row using the copied properties.
        // Thus, NO user customization, notes, or history are silently lost.
        DateTime resolvedCreatedAt = now;
        final ReminderRule existing;

        if (existingByTarget != null) {
          existing = existingByTarget;
          resolvedCreatedAt = existingByTarget.createdAt;

          await (database.delete(
            database.reminderRules,
          )..where((r) => r.id.equals(existingByTarget.id))).go();
          changed = true;
        } else {
          existing = existingById!;
          resolvedCreatedAt = existingById.createdAt;
        }

        // Resolve scheduleType safety
        final bool isScheduleValid = _isValidScheduleType(
          existing.scheduleType,
        );
        final finalSchedule = isScheduleValid
            ? existing.scheduleType
            : C.scheduleType;

        int? finalHour;
        int? finalMinute;
        int? finalFixedTimeMinutes;
        String? finalPrayerName;
        int? finalOffsetMinutes;

        if (finalSchedule == 'fixed_time' ||
            finalSchedule == ReminderScheduleType.fixedTime.value) {
          finalHour = existing.hour ?? C.hour;
          finalMinute = existing.minute ?? C.minute;
          if (finalHour == null || finalMinute == null) {
            if (existing.fixedTimeMinutes != null) {
              finalHour = existing.fixedTimeMinutes! ~/ 60;
              finalMinute = existing.fixedTimeMinutes! % 60;
            } else if (C.fixedTimeMinutes != null) {
              finalHour = C.fixedTimeMinutes! ~/ 60;
              finalMinute = C.fixedTimeMinutes! % 60;
            }
          }
          finalHour ??= 9;
          finalMinute ??= 0;
          finalFixedTimeMinutes = finalHour * 60 + finalMinute;
        } else {
          finalPrayerName =
              existing.prayerName ?? existing.anchorPrayer ?? C.prayerName;
          finalOffsetMinutes =
              existing.offsetMinutes ??
              existing.anchorOffset ??
              C.offsetMinutes;
          // Fallback if null
          finalPrayerName ??= C.prayerName;
          finalOffsetMinutes ??= C.offsetMinutes;
        }

        final finalDeliveryMode = existing.deliveryMode.isNotEmpty
            ? existing.deliveryMode
            : C.deliveryMode;

        // Check if anything needs to be updated/repaired
        final needsRepair =
            existingByTarget != null ||
            existing.id != C.id ||
            existing.targetType != C.targetType ||
            existing.targetId != C.targetId ||
            existing.titleKey != C.titleKey ||
            !existing.isCore ||
            existing.canDisable ||
            !existing.isEnabled ||
            existing.deletedAt != null ||
            existing.scheduleType != finalSchedule ||
            existing.hour != finalHour ||
            existing.minute != finalMinute ||
            existing.fixedTimeMinutes != finalFixedTimeMinutes ||
            (finalSchedule != 'fixed_time' &&
                finalSchedule != ReminderScheduleType.fixedTime.value &&
                (existing.prayerName != finalPrayerName ||
                    existing.offsetMinutes != finalOffsetMinutes)) ||
            existing.deliveryMode != finalDeliveryMode;

        if (needsRepair) {
          await database
              .into(database.reminderRules)
              .insertOnConflictUpdate(
                ReminderRulesCompanion(
                  id: drift.Value(C.id),
                  remoteId: drift.Value(existing.remoteId),
                  userId: drift.Value(existing.userId),
                  targetType: drift.Value(C.targetType),
                  targetId: drift.Value(C.targetId),
                  title: drift.Value(C.title),
                  titleKey: drift.Value(C.titleKey),
                  descriptionKey: drift.Value(existing.descriptionKey),
                  isCore: const drift.Value(true),
                  canDisable: const drift.Value(false),
                  isEnabled: const drift.Value(true),
                  deletedAt: const drift.Value(null),
                  scheduleType: drift.Value(finalSchedule),
                  hour: drift.Value(finalHour),
                  minute: drift.Value(finalMinute),
                  fixedTimeMinutes: drift.Value(finalFixedTimeMinutes),
                  repeatDays: drift.Value(existing.repeatDays),
                  daysOfWeek: drift.Value(existing.daysOfWeek),
                  prayerName: drift.Value(finalPrayerName),
                  offsetMinutes: drift.Value(finalOffsetMinutes),
                  anchorPrayer: drift.Value(finalPrayerName),
                  anchorOffset: drift.Value(finalOffsetMinutes),
                  deliveryMode: drift.Value(finalDeliveryMode),
                  tone: drift.Value(existing.tone),
                  snoozePolicy: drift.Value(existing.snoozePolicy),
                  vibrationEnabled: drift.Value(existing.vibrationEnabled),
                  soundKey: drift.Value(existing.soundKey),
                  syncStatus: drift.Value(existing.syncStatus),
                  note: drift.Value(existing.note),
                  categoryId: drift.Value(existing.categoryId),
                  createdAt: drift.Value(resolvedCreatedAt),
                  updatedAt: drift.Value(now),
                ),
              );
          changed = true;
        }
      }
    });

    return changed;
  }

  Future<AppLocalizations> loadL10n() async {
    final db = _database;
    if (db == null) {
      return await AppLocalizations.delegate.load(const Locale('bn'));
    }
    final setting = await (db.select(
      db.appSettings,
    )..where((s) => s.key.equals('app.locale'))).getSingleOrNull();
    final langCode = setting?.value ?? 'bn';
    return await AppLocalizations.delegate.load(Locale(langCode));
  }

  Future<(String, String)> resolveTitleAndBody(ReminderRule rule) async {
    try {
      final l10n = await loadL10n();

      String title = rule.title;
      if (rule.titleKey != null && rule.titleKey!.isNotEmpty) {
        title = resolveTitleFromKey(l10n, rule.titleKey!, rule.title);
      }

      String body = rule.note ?? '';
      if (rule.descriptionKey != null && rule.descriptionKey!.isNotEmpty) {
        body = resolveNoteFromKey(l10n, rule.descriptionKey!, rule.note ?? '');
      }

      return (title, body);
    } catch (_) {
      return (rule.title, rule.note ?? '');
    }
  }

  String resolveTitleFromKey(
    AppLocalizations l10n,
    String key,
    String fallback,
  ) {
    return switch (key) {
      'core_reminder_fajr' || 'corePrayerFajr' => l10n.core_reminder_fajr,
      'core_reminder_dhuhr' || 'corePrayerDhuhr' => l10n.core_reminder_dhuhr,
      'core_reminder_asr' || 'corePrayerAsr' => l10n.core_reminder_asr,
      'core_reminder_maghrib' ||
      'corePrayerMaghrib' => l10n.core_reminder_maghrib,
      'core_reminder_isha' || 'corePrayerIsha' => l10n.core_reminder_isha,
      'core_reminder_morning_azkar' ||
      'coreAzkarMorning' => l10n.core_reminder_morning_azkar,
      'core_reminder_evening_azkar' ||
      'coreAzkarEvening' => l10n.core_reminder_evening_azkar,
      'core_reminder_night_amal' ||
      'coreNightAmal' => l10n.core_reminder_night_amal,
      'tahajjudWakeupPreset' => l10n.tahajjudWakeupPreset,
      'suhurReminderPreset' => l10n.suhurReminderPreset,
      'surahKahfFridayPreset' => l10n.surahKahfFridayPreset,
      'jumuahPrepPreset' => l10n.jumuahPrepPreset,
      'sleepReminderFajrPreset' => l10n.sleepReminderFajrPreset,
      'streakProtectionPreset' => l10n.streakProtectionPreset,
      _ => fallback,
    };
  }

  String resolveNoteFromKey(
    AppLocalizations l10n,
    String key,
    String fallback,
  ) {
    return switch (key) {
      'tahajjudWakeupPresetNote' => l10n.tahajjudWakeupPresetNote,
      'suhurReminderPresetNote' => l10n.suhurReminderPresetNote,
      'surahKahfFridayPresetNote' => l10n.surahKahfFridayPresetNote,
      'jumuahPrepPresetNote' => l10n.jumuahPrepPresetNote,
      'sleepReminderFajrPresetNote' => l10n.sleepReminderFajrPresetNote,
      'streakProtectionPresetNote' => l10n.streakProtectionPresetNote,
      _ => fallback,
    };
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

class _CoreDef {
  final String id;
  final String targetType;
  final String targetId;
  final String title;
  final String titleKey;
  final String scheduleType;
  final String? prayerName;
  final int? offsetMinutes;
  final int? fixedTimeMinutes;
  final int? hour;
  final int? minute;
  final String deliveryMode;

  const _CoreDef({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.title,
    required this.titleKey,
    required this.scheduleType,
    this.prayerName,
    this.offsetMinutes,
    this.fixedTimeMinutes,
    this.hour,
    this.minute,
    required this.deliveryMode,
  });
}

bool _isValidScheduleType(String? type) {
  if (type == null || type.isEmpty) return false;
  return ReminderScheduleType.values.any((t) => t.value == type) ||
      type == 'fixed_time' ||
      type == 'before_prayer' ||
      type == 'after_prayer' ||
      type == 'before_prayer_start' ||
      type == 'after_prayer_start' ||
      type == 'before_prayer_end' ||
      type == 'before_jamaah' ||
      type == 'after_jamaah';
}
