import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:drift/drift.dart' as drift;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import 'reminder_repository.dart';
import 'reminder_rule_id_utils.dart';
import 'reminder_snooze_utils.dart';

final reminderNotificationServiceProvider =
    Provider<ReminderNotificationService>((ref) {
      return ReminderNotificationService(
        plugin: ReminderNotificationService.sharedPlugin,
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

const _dismissActionId = 'dismiss';
const _snoozeActionId = 'snooze';
const _pendingNotificationActionFile = 'pending_reminder_actions.jsonl';
const int fixedStrongAlarmScheduleWindowOccurrences = 7;
const _beepChannelMigrationV5SettingKey =
    'reminder_beep_channel_migration_v5_done';
const _defaultSoundChannelMigrationV6SettingKey =
    'reminder_default_sound_channel_migration_v6_done';
const _gentleBeepTestNotificationId = 20260531;
const _silentTestNotificationId = 20260532;
const _gentleTestNotificationId = 20260533;

class ReminderNotificationChannelLabels {
  const ReminderNotificationChannelLabels({
    required this.softName,
    required this.softDescription,
    required this.gentleName,
    required this.gentleDescription,
    required this.prayerName,
    required this.prayerDescription,
    required this.strongServiceName,
    required this.strongServiceDescription,
    required this.strongFallbackName,
    required this.strongFallbackDescription,
    required this.azkarName,
    required this.azkarDescription,
    required this.jamaahName,
    required this.jamaahDescription,
  });

  factory ReminderNotificationChannelLabels.fromL10n(AppLocalizations l10n) {
    return ReminderNotificationChannelLabels(
      softName: l10n.reminderChannelSoftName,
      softDescription: l10n.reminderChannelSoftDescription,
      gentleName: l10n.reminderChannelGentleName,
      gentleDescription: l10n.reminderChannelGentleDescription,
      prayerName: l10n.reminderChannelPrayerName,
      prayerDescription: l10n.reminderChannelPrayerDescription,
      strongServiceName: l10n.reminderChannelStrongServiceName,
      strongServiceDescription: l10n.reminderChannelStrongServiceDescription,
      strongFallbackName: l10n.reminderChannelStrongFallbackName,
      strongFallbackDescription: l10n.reminderChannelStrongFallbackDescription,
      azkarName: l10n.reminderChannelAzkarName,
      azkarDescription: l10n.reminderChannelAzkarDescription,
      jamaahName: l10n.reminderChannelJamaahName,
      jamaahDescription: l10n.reminderChannelJamaahDescription,
    );
  }

  static Future<ReminderNotificationChannelLabels> loadEnglishFallback() async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    return ReminderNotificationChannelLabels.fromL10n(l10n);
  }

  final String softName;
  final String softDescription;
  final String gentleName;
  final String gentleDescription;
  final String prayerName;
  final String prayerDescription;
  final String strongServiceName;
  final String strongServiceDescription;
  final String strongFallbackName;
  final String strongFallbackDescription;
  final String azkarName;
  final String azkarDescription;
  final String jamaahName;
  final String jamaahDescription;

  String nameForId(String id) {
    return switch (id) {
      ReminderNotificationService.channelSoft => softName,
      ReminderNotificationService.channelGentle => gentleName,
      ReminderNotificationService.channelGentleV6 => gentleName,
      ReminderNotificationService.channelPrayerAlerts => prayerName,
      ReminderNotificationService.channelPrayerAlertsV6 => prayerName,
      ReminderNotificationService.channelAzkar => azkarName,
      ReminderNotificationService.channelAzkarV6 => azkarName,
      ReminderNotificationService.channelJamaah => jamaahName,
      ReminderNotificationService.channelJamaahV6 => jamaahName,
      ReminderNotificationService.channelStrongAlarmService =>
        strongServiceName,
      ReminderNotificationService.channelStrongAlarmFallback =>
        strongFallbackName,
      _ => gentleName,
    };
  }

  String descriptionForId(String id) {
    return switch (id) {
      ReminderNotificationService.channelSoft => softDescription,
      ReminderNotificationService.channelGentle => gentleDescription,
      ReminderNotificationService.channelGentleV6 => gentleDescription,
      ReminderNotificationService.channelPrayerAlerts => prayerDescription,
      ReminderNotificationService.channelPrayerAlertsV6 => prayerDescription,
      ReminderNotificationService.channelAzkar => azkarDescription,
      ReminderNotificationService.channelAzkarV6 => azkarDescription,
      ReminderNotificationService.channelJamaah => jamaahDescription,
      ReminderNotificationService.channelJamaahV6 => jamaahDescription,
      ReminderNotificationService.channelStrongAlarmService =>
        strongServiceDescription,
      ReminderNotificationService.channelStrongAlarmFallback =>
        strongFallbackDescription,
      _ => gentleDescription,
    };
  }
}

@pragma('vm:entry-point')
void reminderNotificationBackgroundResponse(NotificationResponse response) {
  unawaited(_handleBackgroundNotificationResponse(response));
}

Future<void> _handleBackgroundNotificationResponse(
  NotificationResponse response,
) async {
  final request = _NotificationActionRequest.fromResponse(response);
  if (request == null || !request.isAlarmAction) return;

  try {
    DartPluginRegistrant.ensureInitialized();
    WidgetsFlutterBinding.ensureInitialized();
    final db = AppDatabase();
    try {
      final service = ReminderNotificationService(
        plugin: ReminderNotificationService.sharedPlugin,
        database: db,
      );
      await service.initialize();
      await service._handlePendingAction(request);
    } finally {
      await db.close();
    }
  } catch (_) {
    await _deferNotificationAction(request);
  }
}

Future<File> _pendingNotificationActionStore() async {
  final dir = await getApplicationSupportDirectory();
  return File(p.join(dir.path, _pendingNotificationActionFile));
}

Future<void> _deferNotificationAction(
  _NotificationActionRequest request,
) async {
  try {
    final file = await _pendingNotificationActionStore();
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    await file.writeAsString(
      '${jsonEncode(request.toJson())}\n',
      mode: FileMode.append,
      flush: true,
    );
  } catch (_) {
    // Background callbacks must never crash the app if persistence is unavailable.
  }
}

class ReminderNotificationService with WidgetsBindingObserver {
  ReminderNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    AppDatabase? database,
  }) : _plugin = plugin ?? sharedPlugin,
       _database = database;

  static final FlutterLocalNotificationsPlugin sharedPlugin =
      FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final AppDatabase? _database;
  bool _initialized = false;

  FlutterLocalNotificationsPlugin get plugin => _plugin;

  static const MethodChannel _nativeAlarmChannel = MethodChannel(
    'iam/native_alarm',
  );

  static final ValueNotifier<String?> activeAlarmRuleIdNotifier =
      ValueNotifier<String?>(null);
  static final ValueNotifier<String?> activeNativeAlarmIdNotifier =
      ValueNotifier<String?>(null);

  static const String channelSoft = 'iam_soft_reminders_v4';
  static const String channelGentle = 'iam_gentle_beep_v5';
  static const String channelGentleV6 = 'iam_gentle_default_v6';
  static const String channelPrayerAlerts = 'iam_prayer_alerts_v5';
  static const String channelPrayerAlertsV6 = 'iam_prayer_alerts_default_v6';
  static const String channelAzkar = 'iam_azkar_v5';
  static const String channelAzkarV6 = 'iam_azkar_default_v6';
  static const String channelJamaah = 'iam_jamaah_v5';
  static const String channelJamaahV6 = 'iam_jamaah_default_v6';
  static const String channelStrongAlarmService = 'iam_strong_alarm_service_v5';
  static const String channelStrongAlarmFallback =
      'iam_strong_alarm_fallback_v5';

  Future<void> initialize({
    ReminderNotificationChannelLabels? channelLabels,
  }) async {
    if (_initialized) return;
    WidgetsBinding.instance.addObserver(this);

    _nativeAlarmChannel.setMethodCallHandler((call) async {
      if (call.method == 'alarmTriggered') {
        final activeId = call.arguments as String?;
        if (activeId != null && activeId.isNotEmpty) {
          activeNativeAlarmIdNotifier.value = activeId;
          activeAlarmRuleIdNotifier.value = baseReminderRuleId(activeId);
        }
      } else if (call.method == 'alarmStopped') {
        activeNativeAlarmIdNotifier.value = null;
        activeAlarmRuleIdNotifier.value = null;
      }
    });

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
      onDidReceiveNotificationResponse: handleNotificationResponse,
      onDidReceiveBackgroundNotificationResponse:
          reminderNotificationBackgroundResponse,
    );

    try {
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails != null && launchDetails.didNotificationLaunchApp) {
        final response = launchDetails.notificationResponse;
        if (response != null) {
          await handleNotificationResponse(response);
        }
      }
    } catch (_) {}

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      final labels = channelLabels ?? await _loadChannelLabels();

      // Android notification channel names/descriptions are controlled by the
      // OS after first creation. These localized labels apply when the channel
      // is first created; existing user-created channels may keep their
      // previous names.
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelSoft,
          labels.softName,
          description: labels.softDescription,
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelGentle,
          labels.gentleName,
          description: labels.gentleDescription,
          importance: Importance.high,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('beep'),
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelGentleV6,
          labels.gentleName,
          description: labels.gentleDescription,
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelPrayerAlerts,
          labels.prayerName,
          description: labels.prayerDescription,
          importance: Importance.high,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('beep'),
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelPrayerAlertsV6,
          labels.prayerName,
          description: labels.prayerDescription,
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelStrongAlarmService,
          labels.strongServiceName,
          description: labels.strongServiceDescription,
          importance: Importance.high,
          playSound: false,
          enableVibration: false,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelStrongAlarmFallback,
          labels.strongFallbackName,
          description: labels.strongFallbackDescription,
          importance: Importance.max,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('alarm'),
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelAzkar,
          labels.azkarName,
          description: labels.azkarDescription,
          importance: Importance.high,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('beep'),
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelAzkarV6,
          labels.azkarName,
          description: labels.azkarDescription,
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelJamaah,
          labels.jamaahName,
          description: labels.jamaahDescription,
          importance: Importance.high,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('beep'),
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelJamaahV6,
          labels.jamaahName,
          description: labels.jamaahDescription,
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );
    }

    try {
      await syncPendingNativeActions();
    } catch (_) {}
    try {
      await checkActiveNativeAlarm();
    } catch (_) {}

    _initialized = true;
  }

  Future<ReminderNotificationChannelLabels> _loadChannelLabels() async {
    try {
      final l10n = await loadBackgroundL10n(_database);
      return ReminderNotificationChannelLabels.fromL10n(l10n);
    } catch (_) {
      return ReminderNotificationChannelLabels.loadEnglishFallback();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkActiveNativeAlarm();
      syncPendingNativeActions();
    }
  }

  Future<void> checkActiveNativeAlarm() async {
    try {
      final bool isRunning =
          await _nativeAlarmChannel.invokeMethod<bool>(
            'isNativeAlarmRunning',
          ) ??
          false;
      if (isRunning) {
        final activeId = await _nativeAlarmChannel.invokeMethod<String?>(
          'getActiveAlarmRuleId',
        );
        if (activeId != null && activeId.isNotEmpty) {
          activeNativeAlarmIdNotifier.value = activeId;
          activeAlarmRuleIdNotifier.value = baseReminderRuleId(activeId);
        } else {
          activeNativeAlarmIdNotifier.value = null;
          activeAlarmRuleIdNotifier.value = null;
        }
      } else {
        activeNativeAlarmIdNotifier.value = null;
        activeAlarmRuleIdNotifier.value = null;
      }
    } catch (e) {
      activeNativeAlarmIdNotifier.value = null;
      activeAlarmRuleIdNotifier.value = null;
      debugPrint('Error checking active native alarm: $e');
    }
  }

  Future<void> handleNotificationResponse(NotificationResponse response) async {
    final request = _NotificationActionRequest.fromResponse(response);
    if (request == null) return;

    if (request.isAlarmAction) {
      activeNativeAlarmIdNotifier.value = null;
      activeAlarmRuleIdNotifier.value = null;
      if (_database == null) {
        await _deferNotificationAction(request);
      } else {
        await _handlePendingAction(request);
      }
      return;
    }

    final rule = await _ruleForId(request.ruleId);
    if (rule != null && rule.deliveryMode == DeliveryMode.strongAlarm.value) {
      activeAlarmRuleIdNotifier.value = baseReminderRuleId(request.ruleId);
    }
  }

  Future<bool> _handlePendingAction(_NotificationActionRequest request) async {
    final rule = await _ruleForId(request.ruleId);
    if (rule == null || rule.deliveryMode != DeliveryMode.strongAlarm.value) {
      return false;
    }

    switch (request.actionId) {
      case _dismissActionId:
        await dismissReminder(rule);
        return true;
      case _snoozeActionId:
        await snoozeReminder(rule);
        return true;
    }
    return false;
  }

  Future<void> processPendingNotificationResponses() async {
    final db = _database;
    if (db == null) return;

    final file = await _pendingNotificationActionStore();
    if (!await file.exists()) return;

    final lines = await file.readAsLines();
    await file.delete();

    for (final line in lines) {
      try {
        final decoded = jsonDecode(line);
        if (decoded is! Map<String, Object?>) continue;
        final request = _NotificationActionRequest.fromJson(decoded);
        if (request != null) {
          await _handlePendingAction(request);
        }
      } catch (_) {
        // Ignore malformed deferred actions.
      }
    }
  }

  Future<ReminderRule?> _ruleForId(String ruleId) async {
    final db = _database;
    if (db == null) return null;
    final baseRuleId = baseReminderRuleId(ruleId);
    return (db.select(
      db.reminderRules,
    )..where((r) => r.id.equals(baseRuleId))).getSingleOrNull();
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

  Future<bool> requestFullScreenIntentPermission() async {
    await initialize();
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await androidPlugin?.requestFullScreenIntentPermission();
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

  Future<bool> areNotificationsAllowed() => checkNotificationPermission();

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

  Future<bool> canScheduleExactAlarms() => checkExactAlarmPermission();

  Future<bool> checkExactAlarmPermission() async {
    try {
      final bool? allowed = await _nativeAlarmChannel.invokeMethod<bool>(
        'canScheduleExactAlarms',
      );
      return allowed ?? true;
    } catch (_) {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        final enabled = await androidPlugin.canScheduleExactNotifications();
        return enabled ?? false;
      }
    }
    return true;
  }

  Future<bool> scheduleStandardWake({
    required String ruleId,
    required int notificationId,
    required int triggerAtMillis,
  }) async {
    try {
      final success = await _nativeAlarmChannel.invokeMethod<bool>('scheduleStandardWake', {
        'ruleId': ruleId,
        'notificationId': notificationId,
        'triggerAtMillis': triggerAtMillis,
      });
      return success ?? false;
    } catch (e) {
      debugPrint('Error scheduling standard wake: $e');
      return false;
    }
  }

  Future<void> cancelStandardWake({required int notificationId}) async {
    try {
      await _nativeAlarmChannel.invokeMethod('cancelStandardWake', {
        'notificationId': notificationId,
      });
    } catch (e) {
      debugPrint('Error canceling standard wake: $e');
    }
  }

  Future<void> openExactAlarmSettings() async {
    try {
      await _nativeAlarmChannel.invokeMethod<bool>('openExactAlarmSettings');
    } catch (_) {
      await requestExactAlarmPermission();
    }
  }

  Future<bool> canUseFullScreenIntent() async {
    try {
      final bool? allowed = await _nativeAlarmChannel.invokeMethod<bool>(
        'canUseFullScreenIntent',
      );
      return allowed ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> openFullScreenIntentSettings() async {
    try {
      final bool? success = await _nativeAlarmChannel.invokeMethod<bool>(
        'openFullScreenIntentSettings',
      );
      return success ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isAlarmChannelHighImportance() async {
    try {
      final bool? highImportance = await _nativeAlarmChannel.invokeMethod<bool>(
        'isAlarmChannelHighImportance',
      );
      return highImportance ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> openAlarmNotificationChannelSettings() async {
    try {
      await _nativeAlarmChannel.invokeMethod<bool>(
        'openAlarmNotificationChannelSettings',
      );
    } catch (_) {}
  }

  Future<void> openStrongAlarmChannelSettings() async {
    try {
      await _nativeAlarmChannel.invokeMethod<bool>(
        'openStrongAlarmChannelSettings',
      );
    } catch (_) {
      await openAlarmNotificationChannelSettings();
    }
  }

  Future<void> openNotificationChannelSettings(String channelId) async {
    try {
      await _nativeAlarmChannel.invokeMethod<bool>(
        'openNotificationChannelSettings',
        {'channelId': channelId},
      );
    } catch (_) {}
  }

  Future<void> openAppNotificationSettings() async {
    try {
      await _nativeAlarmChannel.invokeMethod<bool>(
        'openAppNotificationSettings',
      );
    } catch (_) {}
  }

  Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      final bool? ignored = await _nativeAlarmChannel.invokeMethod<bool>(
        'isIgnoringBatteryOptimizations',
      );
      return ignored ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> openBatteryOptimizationSettings() async {
    try {
      await _nativeAlarmChannel.invokeMethod<bool>(
        'openBatteryOptimizationSettings',
      );
    } catch (_) {}
  }

  Future<void> requestIgnoreBatteryOptimizations() async {
    try {
      await _nativeAlarmChannel.invokeMethod<bool>(
        'requestIgnoreBatteryOptimizations',
      );
    } catch (_) {
      await openBatteryOptimizationSettings();
    }
  }

  Future<String?> getDeviceManufacturer() async {
    try {
      return await _nativeAlarmChannel.invokeMethod<String>(
        'getDeviceManufacturer',
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> canOpenManufacturerAutoStartSettings() async {
    try {
      final bool? canOpen = await _nativeAlarmChannel.invokeMethod<bool>(
        'canOpenManufacturerAutoStartSettings',
      );
      return canOpen ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openManufacturerAutoStartSettings() async {
    try {
      await _nativeAlarmChannel.invokeMethod<bool>(
        'openManufacturerAutoStartSettings',
      );
    } catch (_) {}
  }

  static String getChannelId({
    required String deliveryMode,
    required String targetType,
    required String targetId,
    required String? scheduleType,
    required String? categoryId,
  }) {
    if (deliveryMode == DeliveryMode.strongAlarm.value) {
      return channelStrongAlarmFallback;
    }
    if (deliveryMode == DeliveryMode.silentNotification.value) {
      return channelSoft;
    }

    if (scheduleType == ReminderScheduleType.beforeJamaah.value ||
        scheduleType == ReminderScheduleType.afterJamaah.value ||
        targetId.toLowerCase().contains('jamaah') ||
        (categoryId != null && categoryId.toLowerCase().contains('jamaah'))) {
      return channelJamaahV6;
    }

    if (targetId.toLowerCase().contains('azkar') ||
        targetId.toLowerCase().contains('dhikr') ||
        (categoryId != null &&
            (categoryId.toLowerCase().contains('azkar') ||
                categoryId.toLowerCase().contains('dhikr')))) {
      return channelAzkarV6;
    }

    if (targetType == ReminderTargetType.prayer.value ||
        scheduleType == ReminderScheduleType.beforePrayerStart.value ||
        scheduleType == ReminderScheduleType.afterPrayerStart.value ||
        scheduleType == ReminderScheduleType.beforePrayerEnd.value ||
        scheduleType == ReminderScheduleType.beforePrayer.value ||
        scheduleType == ReminderScheduleType.afterPrayer.value) {
      return channelPrayerAlertsV6;
    }

    return channelGentleV6;
  }

  static String payloadFor(ReminderRule rule) {
    return 'reminder:${rule.id}:${rule.targetType}:${rule.targetId}';
  }

  AndroidNotificationDetails detailsForMode({
    required String deliveryMode,
    required String targetType,
    required String targetId,
    required String? scheduleType,
    required String? categoryId,
    required AppLocalizations l10n,
    bool exactAlarmAllowed = true,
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
    // Android 8+ applies vibration at channel level, so beep channels keep a
    // stable vibration policy instead of pretending this is reliable per rule.
    final enableVibration =
        deliveryMode != DeliveryMode.silentNotification.value;
    final sound = deliveryMode == DeliveryMode.silentNotification.value
        ? null
        : (deliveryMode == DeliveryMode.strongAlarm.value
              ? const RawResourceAndroidNotificationSound('alarm')
              : null);

    final actions = deliveryMode == DeliveryMode.strongAlarm.value
        ? [
            AndroidNotificationAction(
              _dismissActionId,
              l10n.dismissAction,
              showsUserInterface: false,
            ),
            AndroidNotificationAction(
              _snoozeActionId,
              l10n.snoozeAction,
              showsUserInterface: false,
            ),
          ]
        : null;

    final isAlarm = deliveryMode == DeliveryMode.strongAlarm.value;
    final channelLabels = ReminderNotificationChannelLabels.fromL10n(l10n);

    return AndroidNotificationDetails(
      channelId,
      channelLabels.nameForId(channelId),
      channelDescription: channelLabels.descriptionForId(channelId),
      importance: importance,
      priority: priority,
      playSound: playSound,
      sound: sound,
      enableVibration: enableVibration,
      fullScreenIntent: isAlarm && exactAlarmAllowed,
      vibrationPattern: deliveryMode == DeliveryMode.silentNotification.value
          ? Int64List(0)
          : null,
      actions: actions,
      category: isAlarm
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
      visibility: isAlarm ? null : NotificationVisibility.public,
    );
  }

  Future<void> scheduleReminder(ReminderRule rule) async {
    await initialize();
    await cancelReminder(rule);

    if (!rule.isEnabled) return;
    if (rule.scheduleType != ReminderScheduleType.fixedTime.value) return;

    final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);

    if (rule.deliveryMode == DeliveryMode.strongAlarm.value) {
      final occurrences = _nextFixedReminderOccurrences(rule);

      if (occurrences.isNotEmpty) {
        final resolved = await resolveTitleAndBody(rule);
        final l10n = await loadL10n();
        var allSuccess = true;
        final scheduledNativeRuleIds = <String>[];

        for (final date in occurrences) {
          final nativeRuleId = _fixedStrongAlarmNativeRuleId(rule, date);
          try {
            debugPrint(
              'Scheduling native alarm labels: dismiss=${l10n.dismissAction}, snooze=${l10n.snoozeAction}',
            );
            final res = await _nativeAlarmChannel
                .invokeMethod<bool>('scheduleStrongAlarm', {
                  'ruleId': nativeRuleId,
                  'title': resolved.$1,
                  'body': resolved.$2,
                  'triggerAtMillis': date.millisecondsSinceEpoch,
                  'payload': payloadFor(rule),
                  'dismissLabel': l10n.dismissAction,
                  'snoozeLabel': l10n.snoozeAction,
                  'snoozeMinutes': snoozeMinutesForRule(rule),
                });
            if (res != true) {
              allSuccess = false;
            } else {
              scheduledNativeRuleIds.add(nativeRuleId);
            }
          } catch (e) {
            debugPrint(
              'Native strong alarm scheduling failed for ${rule.id} on $date: $e',
            );
            allSuccess = false;
          }
        }

        if (allSuccess) {
          return;
        }

        for (final nativeRuleId in scheduledNativeRuleIds) {
          try {
            await _nativeAlarmChannel.invokeMethod('cancelStrongAlarm', {
              'ruleId': nativeRuleId,
            });
          } catch (e) {
            debugPrint(
              'Native strong alarm cleanup failed for $nativeRuleId after partial schedule failure: $e',
            );
          }
        }

        debugPrint(
          'Native scheduling failed for some occurrences. Falling back to local notifications.',
        );
      }
    }

    final (hour, minute) = _fixedReminderTime(rule);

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
    if (rule.deliveryMode == DeliveryMode.strongAlarm.value) {
      if (rule.scheduleType == ReminderScheduleType.fixedTime.value) {
        await _cancelFixedTimeStrongAlarmInstances(rule);
      }
      await _nativeAlarmChannel.invokeMethod('cancelStrongAlarm', {
        'ruleId': rule.id,
      });
    }
    final baseId = _notificationIdFor(rule.id);
    await _plugin.cancel(id: baseId);
    await cancelStandardWake(notificationId: baseId);
    await _plugin.cancel(id: baseId + 999); // Cancel snooze
    await cancelStandardWake(notificationId: baseId + 999);
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      await _plugin.cancel(id: baseId + weekday);
      await cancelStandardWake(notificationId: baseId + weekday);
    }
  }

  int getNotificationIdFor(String ruleId) => _notificationIdFor(ruleId);

  int getSnoozeIdFor(String ruleId) => _notificationIdFor(ruleId) + 999;

  Future<bool> verifyFixedTimeReminderScheduled(ReminderRule rule) async {
    await initialize();
    if (rule.deliveryMode == DeliveryMode.strongAlarm.value) {
      try {
        final occurrences = _nextFixedReminderOccurrences(rule);
        if (occurrences.isEmpty) return true;

        final raw = await _nativeAlarmChannel.invokeMethod<List<dynamic>>(
          'getNativeAlarmDiagnostics',
        );

        for (final date in occurrences) {
          final expectedId = _fixedStrongAlarmNativeRuleId(rule, date);
          final alarmExists = (raw ?? []).any((item) {
            if (item is Map) {
              final ruleId = item['ruleId'] ?? '';
              final pendingIntentExists = item['pendingIntentExists'] == true;
              return ruleId == expectedId && pendingIntentExists;
            }
            return false;
          });
          if (!alarmExists) {
            debugPrint(
              'Verification FAILED: Expected native alarm $expectedId not found or pending intent missing.',
            );
            return false;
          }
        }
        return true;
      } catch (e) {
        debugPrint('Error verifying native alarm: $e');
        return false;
      }
    } else {
      try {
        final pending = await _plugin.pendingNotificationRequests();
        final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);
        final baseId = _notificationIdFor(rule.id);

        if (days.isEmpty) {
          final exists = pending.any((req) => req.id == baseId);
          if (!exists) {
            debugPrint('Verification FAILED: Expected local notification $baseId not found.');
            return false;
          }
        } else {
          for (final weekday in days) {
            final expectedId = baseId + weekday;
            final exists = pending.any((req) => req.id == expectedId);
            if (!exists) {
              debugPrint(
                'Verification FAILED: Expected local notification $expectedId not found.',
              );
              return false;
            }
          }
        }
        return true;
      } catch (e) {
        debugPrint('Error verifying local notifications: $e');
        return false;
      }
    }
  }

  Future<void> cancelNotificationById(int id) async {
    await initialize();
    await _plugin.cancel(id: id);
  }

  Future<bool> needsBeepChannelMigrationV5() async {
    final db = _database;
    if (db == null) return false;
    final setting =
        await (db.select(db.appSettings)..where(
              (row) => row.key.equals(_beepChannelMigrationV5SettingKey),
            ))
            .getSingleOrNull();
    return setting?.value != 'true';
  }

  Future<void> markBeepChannelMigrationV5Done() async {
    final db = _database;
    if (db == null) return;
    await db
        .into(db.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: _beepChannelMigrationV5SettingKey,
            value: 'true',
            updatedAt: DateTime.now(),
          ),
        );
  }

  Future<bool> needsDefaultSoundChannelMigrationV6() async {
    final db = _database;
    if (db == null) return false;
    final setting =
        await (db.select(db.appSettings)..where(
              (row) => row.key.equals(_defaultSoundChannelMigrationV6SettingKey),
            ))
            .getSingleOrNull();
    return setting?.value != 'true';
  }

  Future<void> markDefaultSoundChannelMigrationV6Done() async {
    final db = _database;
    if (db == null) return;
    await db
        .into(db.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: _defaultSoundChannelMigrationV6SettingKey,
            value: 'true',
            updatedAt: DateTime.now(),
          ),
        );
  }

  Future<void> cancelFixedTimeNotificationsForBeepChannelMigration(
    List<ReminderRule> activeRules,
  ) async {
    for (final rule in activeRules) {
      if (rule.scheduleType == ReminderScheduleType.fixedTime.value) {
        await cancelReminder(rule);
      }
    }
  }

  Future<void> showGentleReminderTest({
    required String title,
    required String body,
  }) async {
    await initialize();
    final l10n = await loadL10n();
    await _plugin.show(
      id: _gentleBeepTestNotificationId,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: detailsForMode(
          deliveryMode: DeliveryMode.gentleBeep.value,
          targetType: ReminderTargetType.custom.value,
          targetId: 'gentle_beep_test',
          scheduleType: ReminderScheduleType.fixedTime.value,
          categoryId: null,
          l10n: l10n,
        ),
      ),
      payload: 'reminder_gentle_beep_test',
    );
  }

  Future<void> showSilentTest({
    required String title,
    required String body,
  }) async {
    await initialize();
    final l10n = await loadL10n();
    final scheduledDate = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10));

    final wakeSuccess = await scheduleStandardWake(
      ruleId: 'silent_test',
      notificationId: _silentTestNotificationId,
      triggerAtMillis: scheduledDate.millisecondsSinceEpoch,
    );
    if (!wakeSuccess) {
      debugPrint('Warning: Failed to schedule standard wake for silent_test');
    }

    await _plugin.zonedSchedule(
      id: _silentTestNotificationId,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: NotificationDetails(
        android: detailsForMode(
          deliveryMode: DeliveryMode.silentNotification.value,
          targetType: ReminderTargetType.custom.value,
          targetId: 'silent_test',
          scheduleType: ReminderScheduleType.fixedTime.value,
          categoryId: null,
          l10n: l10n,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'reminder_silent_test',
    );
  }

  Future<void> showGentleTest({
    required String title,
    required String body,
  }) async {
    await initialize();
    final l10n = await loadL10n();
    final scheduledDate = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10));

    final wakeSuccess = await scheduleStandardWake(
      ruleId: 'gentle_test',
      notificationId: _gentleTestNotificationId,
      triggerAtMillis: scheduledDate.millisecondsSinceEpoch,
    );
    if (!wakeSuccess) {
      debugPrint('Warning: Failed to schedule standard wake for gentle_test');
    }

    await _plugin.zonedSchedule(
      id: _gentleTestNotificationId,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: NotificationDetails(
        android: detailsForMode(
          deliveryMode: DeliveryMode.gentleBeep.value,
          targetType: ReminderTargetType.custom.value,
          targetId: 'gentle_test',
          scheduleType: ReminderScheduleType.fixedTime.value,
          categoryId: null,
          l10n: l10n,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'reminder_gentle_test',
    );
  }

  List<DateTime> debugNextFixedReminderOccurrences(ReminderRule rule) {
    return _nextFixedReminderOccurrences(rule);
  }

  String debugFixedStrongAlarmNativeRuleId(ReminderRule rule, DateTime date) {
    return _fixedStrongAlarmNativeRuleId(rule, date);
  }

  String debugReminderDateStr(DateTime date) => _prayerNotifDateStr(date);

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

  Future<void> dismissNativeAlarmById(String nativeRuleId) async {
    try {
      await _nativeAlarmChannel.invokeMethod('dismissStrongAlarm', {
        'ruleId': nativeRuleId,
      });
    } catch (e) {
      debugPrint('Error dismissing native alarm by ID $nativeRuleId: $e');
    }
  }

  Future<void> dismissReminder(ReminderRule rule) async {
    await initialize();
    if (rule.deliveryMode == DeliveryMode.strongAlarm.value) {
      final nativeRuleId = _activeNativeRuleIdFor(rule);
      await _nativeAlarmChannel.invokeMethod('dismissStrongAlarm', {
        'ruleId': nativeRuleId,
      });
      final isPrayer =
          rule.scheduleType != ReminderScheduleType.fixedTime.value;
      if (!isPrayer) {
        await scheduleReminder(rule);
      }
      return;
    }
    final isPrayer = rule.scheduleType != ReminderScheduleType.fixedTime.value;
    if (isPrayer) {
      final dateStr = _prayerNotifDateStr(DateTime.now());
      final notifId = _prayerRelativeRuleNotificationId(rule.id, dateStr);
      await _plugin.cancel(id: notifId);
      await cancelStandardWake(notificationId: notifId);
      await _plugin.cancel(id: getSnoozeIdFor(rule.id));
      await cancelStandardWake(notificationId: getSnoozeIdFor(rule.id));
    } else {
      final baseId = _notificationIdFor(rule.id);
      await _plugin.cancel(id: baseId);
      await cancelStandardWake(notificationId: baseId);
      await _plugin.cancel(id: baseId + 999);
      await cancelStandardWake(notificationId: baseId + 999);
      for (
        var weekday = DateTime.monday;
        weekday <= DateTime.sunday;
        weekday++
      ) {
        await _plugin.cancel(id: baseId + weekday);
        await cancelStandardWake(notificationId: baseId + weekday);
      }
      await scheduleReminder(rule);
    }
  }

  Future<void> snoozeReminder(ReminderRule rule) async {
    await initialize();
    if (rule.deliveryMode == DeliveryMode.strongAlarm.value) {
      final minutes = snoozeMinutesForRule(rule);
      final resolved = await resolveTitleAndBody(rule);
      final l10n = await loadL10n();
      final nativeRuleId = _activeNativeRuleIdFor(rule);
      await _nativeAlarmChannel.invokeMethod('snoozeStrongAlarm', {
        'ruleId': nativeRuleId,
        'title': resolved.$1,
        'body': resolved.$2,
        'snoozeMinutes': minutes,
        'payload': payloadFor(rule),
        'dismissLabel': l10n.dismissAction,
        'snoozeLabel': l10n.snoozeAction,
      });
      return;
    }
    final minutes = snoozeMinutesForRule(rule);
    final snoozeTime = DateTime.now().add(Duration(minutes: minutes));
    await scheduleSnooze(rule, snoozeTime);
  }

  String _activeNativeRuleIdFor(ReminderRule rule) {
    final activeNativeRuleId = activeNativeAlarmIdNotifier.value;
    if (activeNativeRuleId != null &&
        baseReminderRuleId(activeNativeRuleId) == rule.id) {
      return activeNativeRuleId;
    }
    return rule.id;
  }

  Future<void> _cancelFixedTimeStrongAlarmInstances(ReminderRule rule) async {
    for (final date in _nextFixedReminderOccurrences(rule)) {
      final nativeRuleId = _fixedStrongAlarmNativeRuleId(rule, date);
      try {
        await _nativeAlarmChannel.invokeMethod('cancelStrongAlarm', {
          'ruleId': nativeRuleId,
        });
      } catch (e) {
        debugPrint(
          'Native fixed-time strong alarm cancellation failed for $nativeRuleId: $e',
        );
      }
    }
  }

  String _fixedStrongAlarmNativeRuleId(ReminderRule rule, DateTime date) {
    return '${rule.id}_${_prayerNotifDateStr(date)}';
  }

  (int, int) _fixedReminderTime(ReminderRule rule) {
    final hour =
        rule.hour ??
        (rule.fixedTimeMinutes != null ? rule.fixedTimeMinutes! ~/ 60 : 0);
    final minute =
        rule.minute ??
        (rule.fixedTimeMinutes != null ? rule.fixedTimeMinutes! % 60 : 0);
    return (hour, minute);
  }

  List<DateTime> _nextFixedReminderOccurrences(
    ReminderRule rule, {
    int maxOccurrences = fixedStrongAlarmScheduleWindowOccurrences,
  }) {
    final (hour, minute) = _fixedReminderTime(rule);
    final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);
    final occurrences = <DateTime>[];
    var checkDate = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
      hour,
      minute,
    );

    while (occurrences.length < maxOccurrences) {
      if (checkDate.isAfter(DateTime.now())) {
        if (days.isEmpty || days.contains(checkDate.weekday)) {
          occurrences.add(checkDate);
        }
      }
      checkDate = checkDate.add(const Duration(days: 1));
    }
    return occurrences;
  }

  Future<bool> isNativeAlarmActive() async {
    try {
      final isRunning = await _nativeAlarmChannel.invokeMethod<bool>(
        'isNativeAlarmRunning',
      );
      return isRunning ?? false;
    } catch (e) {
      debugPrint('Error checking native alarm state: $e');
      return false;
    }
  }

  Future<void> syncPendingNativeActions() async {
    try {
      final String pending =
          await _nativeAlarmChannel.invokeMethod('getPendingActions') ?? '';
      if (pending.isNotEmpty) {
        final seen = <String>{};
        for (final action in _NativePendingAction.parseMany(pending)) {
          if (!seen.add(action.idempotencyKey)) continue;

          if (action.ruleId == 'reminder_reliability_test_alarm' ||
              action.isReliabilityTest) {
            if (activeNativeAlarmIdNotifier.value == action.ruleId ||
                activeAlarmRuleIdNotifier.value == action.ruleId ||
                activeNativeAlarmIdNotifier.value ==
                    'reminder_reliability_test_alarm' ||
                activeAlarmRuleIdNotifier.value ==
                    'reminder_reliability_test_alarm') {
              activeNativeAlarmIdNotifier.value = null;
              activeAlarmRuleIdNotifier.value = null;
            }
            continue;
          }

          if (action.executedByNative) {
            _clearActiveAlarmIfMatches(action.ruleId);
            continue;
          }

          final rule = await _ruleForId(action.baseRuleId);
          if (rule == null) continue;

          if (action.action == _NativePendingActionType.dismiss) {
            await dismissReminder(rule);
          } else if (action.action == _NativePendingActionType.snooze) {
            await snoozeReminder(rule);
          }
        }
      }
    } catch (e) {
      debugPrint('Error syncing native actions: $e');
    }
  }

  void _clearActiveAlarmIfMatches(String nativeRuleId) {
    final baseRuleId = baseReminderRuleId(nativeRuleId);
    final activeNativeRuleId = activeNativeAlarmIdNotifier.value;
    final activeBaseRuleId = activeAlarmRuleIdNotifier.value;

    if (activeNativeRuleId == nativeRuleId ||
        activeBaseRuleId == baseRuleId ||
        (activeNativeRuleId != null &&
            baseReminderRuleId(activeNativeRuleId) == baseRuleId)) {
      activeNativeAlarmIdNotifier.value = null;
      activeAlarmRuleIdNotifier.value = null;
    }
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

    if (rule.deliveryMode != DeliveryMode.strongAlarm.value) {
      final wakeSuccess = await scheduleStandardWake(
        ruleId: rule.id,
        notificationId: snoozeId,
        triggerAtMillis: time.millisecondsSinceEpoch,
      );
      if (!wakeSuccess) {
        debugPrint('Warning: Failed to schedule standard wake for snooze of ${rule.id}');
      }
    }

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
          exactAlarmAllowed: hasExact,
        ),
      ),
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
      payload: payloadFor(rule),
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

    final scheduledDate = _nextTime(hour, minute);

    if (rule.deliveryMode != DeliveryMode.strongAlarm.value) {
      final notifId = _notificationIdFor(rule.id);
      final wakeSuccess = await scheduleStandardWake(
        ruleId: rule.id,
        notificationId: notifId,
        triggerAtMillis: scheduledDate.millisecondsSinceEpoch,
      );
      if (!wakeSuccess) {
        debugPrint('Warning: Failed to schedule standard wake for daily reminder ${rule.id}');
      }
    }

    return _plugin.zonedSchedule(
      id: _notificationIdFor(rule.id),
      title: titleText,
      body: bodyText,
      scheduledDate: scheduledDate,
      notificationDetails: NotificationDetails(
        android: detailsForMode(
          deliveryMode: rule.deliveryMode,
          targetType: rule.targetType,
          targetId: rule.targetId,
          scheduleType: rule.scheduleType,
          categoryId: rule.categoryId,
          l10n: l10n,
          exactAlarmAllowed: hasExact,
        ),
      ),
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payloadFor(rule),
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

    final scheduledDate = _nextWeekdayTime(weekday, hour, minute);

    if (rule.deliveryMode != DeliveryMode.strongAlarm.value) {
      final notifId = _notificationIdFor(rule.id) + weekday;
      final wakeSuccess = await scheduleStandardWake(
        ruleId: rule.id,
        notificationId: notifId,
        triggerAtMillis: scheduledDate.millisecondsSinceEpoch,
      );
      if (!wakeSuccess) {
        debugPrint('Warning: Failed to schedule standard wake for weekly reminder ${rule.id}');
      }
    }

    return _plugin.zonedSchedule(
      id: _notificationIdFor(rule.id) + weekday,
      title: titleText,
      body: bodyText,
      scheduledDate: scheduledDate,
      notificationDetails: NotificationDetails(
        android: detailsForMode(
          deliveryMode: rule.deliveryMode,
          targetType: rule.targetType,
          targetId: rule.targetId,
          scheduleType: rule.scheduleType,
          categoryId: rule.categoryId,
          l10n: l10n,
          exactAlarmAllowed: hasExact,
        ),
      ),
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: payloadFor(rule),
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

        // If an older row already owns the required target, convert it in
        // place when possible. When both rows exist, move the non-core
        // duplicate to a safe target id so the unique target index remains
        // valid without silently deleting the user's reminder.
        DateTime resolvedCreatedAt = now;
        ReminderRule existing;

        if (existingByTarget != null) {
          if (existingById == null) {
            await (database.update(
              database.reminderRules,
            )..where((r) => r.id.equals(existingByTarget.id))).write(
              ReminderRulesCompanion(
                id: drift.Value(C.id),
                updatedAt: drift.Value(now),
              ),
            );
            existing = existingByTarget.copyWith(id: C.id);
            resolvedCreatedAt = existingByTarget.createdAt;
            changed = true;
          } else {
            final migratedTargetId = await _safeMigratedTargetId(
              database,
              existingByTarget.targetType,
              existingByTarget.targetId,
            );
            await (database.update(
              database.reminderRules,
            )..where((r) => r.id.equals(existingByTarget.id))).write(
              ReminderRulesCompanion(
                targetId: drift.Value(migratedTargetId),
                isCore: const drift.Value(false),
                canDisable: const drift.Value(true),
                syncStatus: drift.Value(SyncStatus.pendingUpdate.value),
                updatedAt: drift.Value(now),
              ),
            );
            existing = existingById;
            resolvedCreatedAt = existingById.createdAt;
            changed = true;
          }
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
    return loadBackgroundL10n(_database);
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

enum _NativePendingActionType { dismiss, snooze }

class _NativePendingAction {
  const _NativePendingAction({
    required this.ruleId,
    required this.baseRuleId,
    required this.action,
    required this.executedByNative,
    required this.timestampMillis,
    this.snoozeMinutes,
    this.isReliabilityTest = false,
  });

  final String ruleId;
  final String baseRuleId;
  final _NativePendingActionType action;
  final bool executedByNative;
  final int timestampMillis;
  final int? snoozeMinutes;
  final bool isReliabilityTest;

  DateTime? get timestamp => timestampMillis > 0
      ? DateTime.fromMillisecondsSinceEpoch(timestampMillis)
      : null;

  String get idempotencyKey {
    return '$ruleId:${action.name}:$timestampMillis';
  }

  static List<_NativePendingAction> parseMany(String pending) {
    return pending
        .split(';')
        .map((entry) => entry.trim())
        .where((entry) => entry.isNotEmpty)
        .map(_NativePendingAction.parse)
        .whereType<_NativePendingAction>()
        .toList(growable: false);
  }

  static _NativePendingAction? parse(String entry) {
    if (entry.startsWith('{')) {
      try {
        final decoded = jsonDecode(entry);
        if (decoded is Map<String, Object?>) {
          return _NativePendingAction.fromJson(decoded);
        }
      } catch (_) {
        return null;
      }
    }
    return _NativePendingAction.fromLegacyString(entry);
  }

  static _NativePendingAction? fromJson(Map<String, Object?> json) {
    final action = _parseAction(json['action']);
    if (action == null) return null;

    final snoozeMinutes = json['snoozeMinutes'];
    final timestampMillis = json['timestampMillis'];

    return _NativePendingAction(
      ruleId: json['ruleId'] as String? ?? '',
      baseRuleId: json['baseRuleId'] as String? ?? '',
      action: action,
      executedByNative: json['executedByNative'] == true,
      timestampMillis: timestampMillis is num ? timestampMillis.toInt() : 0,
      snoozeMinutes: snoozeMinutes is num && snoozeMinutes > 0
          ? snoozeMinutes.toInt()
          : null,
      isReliabilityTest: json['isReliabilityTest'] == true,
    );
  }

  static _NativePendingAction? fromLegacyString(String entry) {
    final parts = entry.split(':');
    if (parts.length < 2 || parts[0].isEmpty) return null;
    final action = _parseAction(parts[1]);
    if (action == null) return null;

    final timestampMillis = parts.length > 2
        ? (int.tryParse(parts[2]) ?? 0)
        : 0;

    return _NativePendingAction(
      ruleId: parts[0],
      baseRuleId: baseReminderRuleId(parts[0]),
      action: action,
      // Legacy entries came from Android's native action receiver, which
      // already performed the action before handing it to Flutter.
      executedByNative: true,
      timestampMillis: timestampMillis,
      snoozeMinutes: null,
      isReliabilityTest: false,
    );
  }

  static _NativePendingActionType? _parseAction(Object? value) {
    return switch ('$value'.toUpperCase()) {
      'DISMISS' => _NativePendingActionType.dismiss,
      'SNOOZE' => _NativePendingActionType.snooze,
      _ => null,
    };
  }
}

class _NotificationActionRequest {
  const _NotificationActionRequest({
    required this.ruleId,
    required this.actionId,
    required this.payload,
    required this.createdAt,
  });

  final String ruleId;
  final String actionId;
  final String payload;
  final DateTime createdAt;

  bool get isAlarmAction =>
      actionId == _dismissActionId || actionId == _snoozeActionId;

  static _NotificationActionRequest? fromResponse(
    NotificationResponse response,
  ) {
    final payload = response.payload;
    if (payload == null || !payload.startsWith('reminder:')) return null;
    final parts = payload.split(':');
    if (parts.length < 2 || parts[1].isEmpty) return null;
    return _NotificationActionRequest(
      ruleId: baseReminderRuleId(parts[1]),
      actionId: response.actionId ?? '',
      payload: payload,
      createdAt: DateTime.now(),
    );
  }

  static _NotificationActionRequest? fromJson(Map<String, Object?> json) {
    final ruleId = json['ruleId'];
    final actionId = json['actionId'];
    final payload = json['payload'];
    final createdAt = DateTime.tryParse('${json['createdAt']}');
    if (ruleId is! String ||
        ruleId.isEmpty ||
        actionId is! String ||
        payload is! String ||
        createdAt == null) {
      return null;
    }
    return _NotificationActionRequest(
      ruleId: baseReminderRuleId(ruleId),
      actionId: actionId,
      payload: payload,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() => {
    'ruleId': ruleId,
    'actionId': actionId,
    'payload': payload,
    'createdAt': createdAt.toIso8601String(),
  };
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

Future<String> _safeMigratedTargetId(
  AppDatabase database,
  String targetType,
  String targetId,
) async {
  final timestamp = DateTime.now().millisecondsSinceEpoch;
  for (var i = 0; i < 100; i++) {
    final candidate = '${targetId}_migrated_$timestamp${i == 0 ? '' : '_$i'}';
    final existing =
        await (database.select(database.reminderRules)..where(
              (r) =>
                  r.targetType.equals(targetType) &
                  r.targetId.equals(candidate),
            ))
            .getSingleOrNull();
    if (existing == null) return candidate;
  }
  return '${targetId}_migrated_${DateTime.now().microsecondsSinceEpoch}';
}
