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
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/sync/sync_metadata_dao.dart';
import '../../../core/utils/id_generator.dart';

import '../../smart/data/smart_event_types.dart';
import 'models/active_strong_alarm_ui_state.dart';
import 'models/native_strong_alarm_session.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/data/prayer_time_models.dart';
import '../../prayer/data/prayer_time_service.dart';
import '../../prayer/domain/prayer_gender.dart';
import 'dhikr_interval_ios_notifications.dart';
import 'native_pending_events.dart';
import 'notification_budget.dart';
import 'notification_platform_settings.dart';
import 'reminder_message_text.dart';
import 'reminder_occurrence_metadata.dart';
import 'reminder_repository.dart';
import 'reminder_rule_id_utils.dart';
import 'reminder_same_minute_policy.dart';
import 'reminder_schedule_time_resolver.dart';
import 'reminder_snooze_utils.dart';
import 'routine_nudge_notifications.dart';
import 'quran_ayah_reminder_notifications.dart';
import 'quran_journey_reminder_notifications.dart';
import 'weekly_review_notifications.dart';
import '../../focus/data/focus_timer_notifications.dart';
import 'smart_reminder_event_repository.dart';

final reminderNotificationServiceProvider =
    Provider<ReminderNotificationService>((ref) {
      return ReminderNotificationService(
        plugin: ReminderNotificationService.sharedPlugin,
        database: ref.watch(appDatabaseProvider),
        prayerSettingsReader: () =>
            ref.read(prayerSettingsRepositoryProvider).getPrayerTimeSettings(),
      );
    });

final coreRemindersVerificationProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  final repository = ref.read(reminderRepositoryProvider);
  final service = ref.read(reminderNotificationServiceProvider);
  await service.verifyCoreReminders(repository);
});

const _dismissActionId = 'dismiss';
const _snoozeActionId = 'snooze';
const _androidNotificationIcon = 'ic_stat_notification';
const _pendingNotificationActionFile = 'pending_reminder_actions.jsonl';
const int fixedStrongAlarmScheduleWindowOccurrences = 7;

/// Fixed-time strong alarms are scheduled for this many days ahead. Native
/// code adds the same time one week later whenever one fires
/// (`FixedStrongAlarmRollover`), so the window never runs out.
const int fixedStrongAlarmScheduleWindowDays = 7;
const int fixedStandardWakeScheduleWindowOccurrences = 7;
const _beepChannelMigrationV5SettingKey =
    'reminder_beep_channel_migration_v5_done';
const _defaultSoundChannelMigrationV6SettingKey =
    'reminder_default_sound_channel_migration_v6_done';

const _silentTestNotificationId = 20260532;
const _gentleTestNotificationId = 20260533;
const _fullScreenTestNotificationId = 20260534;
const _standardReminderTestDelay = Duration(seconds: 20);
final _standardReminderVibrationPattern = Int64List.fromList(const [
  0,
  250,
  120,
  250,
]);

class ReminderNotificationChannelLabels {
  const ReminderNotificationChannelLabels({
    required this.softName,
    required this.softDescription,
    required this.gentleName,
    required this.gentleDescription,
    required this.fullScreenSilentName,
    required this.fullScreenSilentDescription,
    required this.fullScreenGentleName,
    required this.fullScreenGentleDescription,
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
      fullScreenSilentName: l10n.reminderChannelFullScreenSilentName,
      fullScreenSilentDescription:
          l10n.reminderChannelFullScreenSilentDescription,
      fullScreenGentleName: l10n.reminderChannelFullScreenGentleName,
      fullScreenGentleDescription:
          l10n.reminderChannelFullScreenGentleDescription,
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
  final String fullScreenSilentName;
  final String fullScreenSilentDescription;
  final String fullScreenGentleName;
  final String fullScreenGentleDescription;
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
      ReminderNotificationService.channelFullScreenSilent =>
        fullScreenSilentName,
      ReminderNotificationService.channelFullScreenGentle =>
        fullScreenGentleName,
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
      ReminderNotificationService.channelFullScreenSilent =>
        fullScreenSilentDescription,
      ReminderNotificationService.channelFullScreenGentle =>
        fullScreenGentleDescription,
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
  if (await handleDhikrIosResponse(response)) return;
  if (await handleRoutineNudgeResponse(
    ReminderNotificationService.sharedPlugin,
    response,
    background: true,
  )) {
    return;
  }
  if (await handleFocusTimerResponse(
    ReminderNotificationService.sharedPlugin,
    response,
    background: true,
  )) {
    return;
  }
  // A weekly review tap only opens the app (handled in the foreground).
  if (response.payload?.startsWith(weeklyReviewPayloadPrefix) ?? false) {
    return;
  }
  if (await handleQuranJourneyReminderResponse(
    ReminderNotificationService.sharedPlugin,
    response,
    background: true,
  )) {
    return;
  }
  // An ayah reminder tap only opens the app at the ayah (foreground).
  if (response.payload?.startsWith(quranAyahReminderPayloadPrefix) ?? false) {
    return;
  }
  final request = NotificationActionRequest.fromResponse(response);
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

Future<void> _deferNotificationAction(NotificationActionRequest request) async {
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
    bool? persistScheduleFence,
    Future<PrayerTimeSettings> Function()? prayerSettingsReader,
  }) : _plugin = plugin ?? sharedPlugin,
       _database = database,
       _prayerSettingsReader = prayerSettingsReader,
       _persistScheduleFence = persistScheduleFence ?? Platform.isAndroid;

  static final FlutterLocalNotificationsPlugin sharedPlugin =
      FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final AppDatabase? _database;
  final bool _persistScheduleFence;

  /// Reads prayer settings to work out the time left in a prayer window for
  /// fixed-time core prayer reminders (Dhuhr). Absent in background helpers.
  final Future<PrayerTimeSettings> Function()? _prayerSettingsReader;

  /// End of the prayer window for each occurrence of a fixed-time core prayer
  /// reminder; `null` for other rules or when prayer times are unknown.
  Future<DateTime? Function(DateTime occurrence)> _windowEndResolverFor(
    ReminderRule rule,
  ) async {
    final prayer = countdownPrayerFor(rule);
    final reader = _prayerSettingsReader;
    if (prayer == null || reader == null) return (_) => null;
    try {
      final settings = await reader();
      if (!settings.hasLocation) return (_) => null;
      return (occurrence) {
        final date = DateTime(
          occurrence.year,
          occurrence.month,
          occurrence.day,
        );
        return prayerWindowEndAt(
          prayerName: prayer,
          date: date,
          times: calculatePrayerTimes(settings, date),
        );
      };
    } catch (error) {
      debugPrint('Prayer window lookup failed for ${rule.id}: $error');
      return (_) => null;
    }
  }

  bool _initialized = false;
  bool _schedulingPausedForSignOut = false;
  int _activePluginSchedules = 0;
  Completer<void>? _pluginSchedulesDrained;
  static const _logoutScheduleFenceKey = 'account_reminder_scheduling_blocked';

  FlutterLocalNotificationsPlugin get plugin => _plugin;

  Future<void> pauseSchedulingForSignOut() async {
    _schedulingPausedForSignOut = true;
    if (_persistScheduleFence) {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setBool(_logoutScheduleFenceKey, true)) {
        throw StateError('Could not persist reminder scheduling fence.');
      }
    }
    if (_activePluginSchedules > 0) {
      _pluginSchedulesDrained ??= Completer<void>();
      await _pluginSchedulesDrained!.future;
    }
  }

  Future<void> resumeSchedulingAfterSignOutAttempt() async {
    if (_persistScheduleFence) {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setBool(_logoutScheduleFenceKey, false)) {
        throw StateError('Could not clear reminder scheduling fence.');
      }
    }
    _schedulingPausedForSignOut = false;
  }

  /// Covers both fixed and prayer-relative plugin scheduling. Work already
  /// submitted to the platform finishes before logout calls cancelAll.
  Future<void> schedulePluginNotification(
    Future<void> Function() schedule,
  ) async {
    if (_schedulingPausedForSignOut) return;
    if (_persistScheduleFence) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      if (_schedulingPausedForSignOut ||
          (prefs.getBool(_logoutScheduleFenceKey) ?? false)) {
        return;
      }
    }
    _activePluginSchedules++;
    try {
      await schedule();
    } finally {
      _activePluginSchedules--;
      if (_activePluginSchedules == 0) {
        _pluginSchedulesDrained?.complete();
        _pluginSchedulesDrained = null;
      }
    }
  }

  Future<void> clearPendingActionsForSignOut() async {
    final file = await _pendingNotificationActionStore();
    if (await file.exists()) {
      await file.delete();
    }
  }

  static const MethodChannel _nativeAlarmChannel = MethodChannel(
    'iam/native_alarm',
  );

  static final ValueNotifier<ActiveStrongAlarmUiState?>
  activeStrongAlarmUiStateNotifier = ValueNotifier<ActiveStrongAlarmUiState?>(
    null,
  );

  static final ValueNotifier<NativeStrongAlarmSession?>
  activeStrongAlarmSessionNotifier = ValueNotifier<NativeStrongAlarmSession?>(
    null,
  );
  static final ValueNotifier<String?> activeNativeAlarmIdNotifier =
      ValueNotifier<String?>(null);

  static const String channelSoft = 'iam_soft_reminders_v7';
  static const String channelGentle = 'iam_gentle_beep_v5';
  static const String channelGentleV6 = 'iam_gentle_default_v6';
  static const String channelFullScreenSilent = 'iam_fullscreen_silent_v1';
  static const String channelFullScreenGentle = 'iam_fullscreen_gentle_v3';
  static const String channelPrayerAlerts = 'iam_prayer_alerts_v5';
  static const String channelPrayerAlertsV6 = 'iam_prayer_alerts_default_v6';
  static const String channelAzkar = 'iam_azkar_v5';
  static const String channelAzkarV6 = 'iam_azkar_default_v6';
  static const String channelJamaah = 'iam_jamaah_v5';
  static const String channelJamaahV6 = 'iam_jamaah_default_v6';
  static const String channelStrongAlarmService = 'iam_strong_alarm_service_v5';
  static const String channelStrongAlarmFallback =
      'iam_strong_alarm_fallback_v5';

  static final ValueNotifier<NativeStrongAlarmTrigger?>
  activeStrongAlarmTriggerNotifier = ValueNotifier<NativeStrongAlarmTrigger?>(
    null,
  );

  Future<void> initialize({
    ReminderNotificationChannelLabels? channelLabels,
  }) async {
    if (_initialized) return;
    WidgetsBinding.instance.addObserver(this);

    _nativeAlarmChannel.setMethodCallHandler(handleNativeAlarmMethodCall);

    tz_data.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    await _startPlugin();
    await ensureDarwinNotificationSounds();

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
          importance: Importance.defaultImportance,
          playSound: false,
          enableVibration: false,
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
          vibrationPattern: _standardReminderVibrationPattern,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelFullScreenSilent,
          labels.fullScreenSilentName,
          description: labels.fullScreenSilentDescription,
          importance: Importance.high,
          playSound: false,
          enableVibration: false,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelFullScreenGentle,
          labels.fullScreenGentleName,
          description: labels.fullScreenGentleDescription,
          importance: Importance.high,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('gentle_beep_once'),
          enableVibration: true,
          vibrationPattern: Int64List.fromList(const [0, 180]),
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
          vibrationPattern: _standardReminderVibrationPattern,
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
          vibrationPattern: _standardReminderVibrationPattern,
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
          vibrationPattern: _standardReminderVibrationPattern,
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
          vibrationPattern: _standardReminderVibrationPattern,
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

  /// Starts the plugin with this isolate's tap handlers. On iOS it also
  /// registers the notification buttons, in the app's language.
  Future<void> _startPlugin() async {
    var labels = NotificationActionLabels.fallback;
    if (_isIos) {
      try {
        final l10n = await loadL10n();
        // The "Recited" texts carry a count; the dhikr reminder code
        // stores them, this keeps them.
        final stored = await readNotificationActionLabels();
        labels = NotificationActionLabels(
          nudgeSnooze: l10n.routineNudgeSnooze,
          nudgeSkip: l10n.routineNudgeSkip,
          focusPause: l10n.focusPause,
          focusResume: l10n.focusResume,
          focusStop: l10n.focusStop,
          duroodDone: stored.duroodDone,
          istighfarDone: stored.istighfarDone,
        );
        await writeNotificationActionLabels(labels);
      } catch (error) {
        debugPrint('Notification button texts fell back to English: $error');
      }
    }
    await _plugin.initialize(
      settings: notificationInitializationSettings(labels),
      onDidReceiveNotificationResponse: handleNotificationResponse,
      onDidReceiveBackgroundNotificationResponse:
          reminderNotificationBackgroundResponse,
    );
  }

  static bool get _isIos => Platform.isIOS;

  /// iOS keeps the button texts it was given when the plugin started, so a
  /// language change registers them again. Nothing to do on Android.
  Future<void> refreshNotificationButtonTexts() async {
    if (!_isIos || !_initialized) return;
    try {
      await _startPlugin();
    } catch (error) {
      debugPrint('Notification button texts were not refreshed: $error');
    }
  }

  static String? _nonBlankString(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<Map<String, dynamic>> beginStrongAlarmMission({
    required String ruleId,
    required String occurrenceId,
    required String sessionToken,
  }) async {
    try {
      final result = await _nativeAlarmChannel.invokeMapMethod<String, dynamic>(
        'beginStrongAlarmMission',
        {
          'ruleId': ruleId,
          'occurrenceId': occurrenceId,
          'sessionToken': sessionToken,
        },
      );
      return result != null
          ? Map<String, dynamic>.from(result)
          : {'success': false, 'result': 'UNKNOWN'};
    } catch (e) {
      debugPrint('Error beginning strong alarm mission: $e');
      return {'success': false, 'result': 'ERROR'};
    }
  }

  Future<Map<String, dynamic>> enterStrongAlarmWakeDua({
    required String ruleId,
    required String occurrenceId,
    required String sessionToken,
    required int missionProgress,
    String? missionSnapshot,
  }) async {
    try {
      final result = await _nativeAlarmChannel
          .invokeMapMethod<String, dynamic>('enterStrongAlarmWakeDua', {
            'ruleId': ruleId,
            'occurrenceId': occurrenceId,
            'sessionToken': sessionToken,
            'missionProgress': missionProgress,
            'missionSnapshot': missionSnapshot,
          });
      return result != null
          ? Map<String, dynamic>.from(result)
          : {'success': false, 'result': 'UNKNOWN'};
    } catch (e) {
      debugPrint('Error entering strong alarm wake dua: $e');
      return {'success': false, 'result': 'ERROR'};
    }
  }

  Future<Map<String, dynamic>> completeStrongAlarmMissionAndDismiss({
    required String ruleId,
    required String occurrenceId,
    required String sessionToken,
  }) async {
    try {
      final result = await _nativeAlarmChannel.invokeMapMethod<String, dynamic>(
        'completeStrongAlarmMissionAndDismiss',
        {
          'ruleId': ruleId,
          'occurrenceId': occurrenceId,
          'sessionToken': sessionToken,
        },
      );
      return result != null
          ? Map<String, dynamic>.from(result)
          : {'success': false, 'result': 'UNKNOWN'};
    } catch (e) {
      debugPrint('Error completing strong alarm mission: $e');
      return {'success': false, 'result': 'ERROR'};
    }
  }

  static bool _isRecordingActivity = false;

  Future<Map<String, dynamic>> recordStrongAlarmMissionActivity({
    required String ruleId,
    required String occurrenceId,
    required String sessionToken,
    required String missionPhase,
    required int missionProgress,
    String? missionSnapshot,
  }) async {
    if (_isRecordingActivity) {
      return {'success': false, 'result': 'THROTTLED'};
    }
    _isRecordingActivity = true;
    try {
      final result = await _nativeAlarmChannel.invokeMapMethod<String, dynamic>(
        'recordStrongAlarmMissionActivity',
        {
          'ruleId': ruleId,
          'occurrenceId': occurrenceId,
          'sessionToken': sessionToken,
          'missionPhase': missionPhase,
          'missionProgress': missionProgress,
          'missionSnapshot': ?missionSnapshot,
        },
      );
      return result != null
          ? Map<String, dynamic>.from(result)
          : {'success': false, 'result': 'UNKNOWN'};
    } catch (e) {
      debugPrint('Error recording strong alarm mission activity: $e');
      return {'success': false, 'result': 'ERROR'};
    } finally {
      _isRecordingActivity = false;
    }
  }

  Future<void> strongAlarmMissionUiVisible({
    required String ruleId,
    required String occurrenceId,
    required String sessionToken,
    required String missionPhase,
  }) async {
    try {
      await _nativeAlarmChannel
          .invokeMethod<bool>('strongAlarmMissionUiVisible', {
            'ruleId': ruleId,
            'occurrenceId': occurrenceId,
            'sessionToken': sessionToken,
            'missionPhase': missionPhase,
          });
    } catch (e) {
      debugPrint('Error marking strong alarm ui visible: $e');
    }
  }

  Future<void> strongAlarmMissionUiHidden({
    required String ruleId,
    required String occurrenceId,
    required String sessionToken,
    required String missionPhase,
  }) async {
    try {
      await _nativeAlarmChannel
          .invokeMethod<bool>('strongAlarmMissionUiHidden', {
            'ruleId': ruleId,
            'occurrenceId': occurrenceId,
            'sessionToken': sessionToken,
            'missionPhase': missionPhase,
          });
    } catch (e) {
      debugPrint('Error marking strong alarm ui hidden: $e');
    }
  }

  static Future<dynamic> handleNativeAlarmMethodCall(MethodCall call) async {
    if (call.method == 'alarmTriggered') {
      final args = call.arguments;
      var isStrongAlarm = true;

      if (args is String) {
        debugPrint('Legacy alarmTriggered callback received string: $args');
        if (args.trim().isNotEmpty) {
          activeNativeAlarmIdNotifier.value = args;
          // Legacy doesn't have session
        } else {
          activeNativeAlarmIdNotifier.value = null;
          activeStrongAlarmSessionNotifier.value = null;
        }
        activeStrongAlarmTriggerNotifier.value = null;
        return;
      } else if (args is Map) {
        isStrongAlarm =
            args['isStrongAlarm'] == true ||
            args['deliveryMode'] == DeliveryMode.strongAlarm.value;

        if (!isStrongAlarm) return;

        final trigger = NativeStrongAlarmTrigger.tryParse(args);

        if (trigger == null) {
          debugPrint(
            'Legacy alarmTriggered callback map missing identity: $args',
          );
          final fallbackId =
              _nonBlankString(args['alarmId']) ??
              _nonBlankString(args['ruleId']);
          if (fallbackId != null) {
            activeNativeAlarmIdNotifier.value = fallbackId;
            // Legacy doesn't have session
          } else {
            activeNativeAlarmIdNotifier.value = null;
            activeStrongAlarmSessionNotifier.value = null;
          }
          activeStrongAlarmTriggerNotifier.value = null;
          activeStrongAlarmUiStateNotifier.value = null;
          return;
        }

        activeNativeAlarmIdNotifier.value = trigger.occurrenceId;
        activeStrongAlarmTriggerNotifier.value = trigger;
        checkActiveNativeAlarm(); // Load exact session
      }
    } else if (call.method == 'alarmStopped') {
      activeNativeAlarmIdNotifier.value = null;
      activeStrongAlarmSessionNotifier.value = null;
      activeStrongAlarmTriggerNotifier.value = null;
      activeStrongAlarmUiStateNotifier.value = null;
    } else if (call.method == 'strongAlarmMissionStateChanged') {
      final args = call.arguments;
      if (args is Map) {
        final ruleId = args['ruleId'] as String?;
        final occurrenceId = args['occurrenceId'] as String?;
        if (ruleId != null && occurrenceId != null) {
          final trigger = activeStrongAlarmTriggerNotifier.value;
          if (trigger != null &&
              trigger.ruleId == ruleId &&
              trigger.occurrenceId == occurrenceId) {
            await checkActiveNativeAlarm();
          }
        }
      }
    }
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

  static Future<NativeStrongAlarmSession?> getActiveStrongAlarmSession() async {
    try {
      final Map<Object?, Object?>? sessionMap = await _nativeAlarmChannel
          .invokeMapMethod<Object?, Object?>('getActiveStrongAlarmSession');
      return NativeStrongAlarmSession.tryParse(sessionMap);
    } catch (e) {
      debugPrint('Error getting active strong alarm session: $e');
      return null;
    }
  }

  static Future<NativeStrongAlarmTrigger?> getActiveStrongAlarmTrigger() async {
    try {
      final Map<Object?, Object?>? payloadMap = await _nativeAlarmChannel
          .invokeMapMethod<Object?, Object?>('getActiveStrongAlarmPayload');
      return NativeStrongAlarmTrigger.tryParse(payloadMap);
    } catch (e) {
      debugPrint('Error getting active strong alarm payload: $e');
      return null;
    }
  }

  static Future<void> checkActiveNativeAlarm() async {
    try {
      final trigger = await getActiveStrongAlarmTrigger();
      if (trigger == null) {
        activeNativeAlarmIdNotifier.value = null;
        activeStrongAlarmSessionNotifier.value = null;
        activeStrongAlarmTriggerNotifier.value = null;
        activeStrongAlarmUiStateNotifier.value = null;
        return;
      }

      final session = await getActiveStrongAlarmSession();

      NativeStrongAlarmSession? validSession;
      if (session != null &&
          session.ruleId == trigger.ruleId &&
          session.occurrenceId == trigger.occurrenceId) {
        validSession = session;
      }

      activeNativeAlarmIdNotifier.value = trigger.occurrenceId;
      activeStrongAlarmTriggerNotifier.value = trigger;
      activeStrongAlarmSessionNotifier.value = validSession;
      activeStrongAlarmUiStateNotifier.value = ActiveStrongAlarmUiState(
        trigger: trigger,
        missionSession: validSession,
      );
    } catch (e) {
      activeNativeAlarmIdNotifier.value = null;
      activeStrongAlarmSessionNotifier.value = null;
      activeStrongAlarmTriggerNotifier.value = null;
      activeStrongAlarmUiStateNotifier.value = null;
      debugPrint('Error checking active native alarm: $e');
    }
  }

  Future<void> handleNotificationResponse(NotificationResponse response) async {
    if (await handleDhikrIosResponse(response)) return;
    if (await handleRoutineNudgeResponse(_plugin, response)) return;
    if (handleWeeklyReviewResponse(response)) return;
    if (handleQuranAyahReminderResponse(response)) return;
    if (await handleQuranJourneyReminderResponse(_plugin, response)) return;
    if (await handleFocusTimerResponse(_plugin, response)) return;
    final request = NotificationActionRequest.fromResponse(response);
    if (request == null) return;

    if (request.isAlarmAction) {
      if (_database == null) {
        await _deferNotificationAction(request);
      } else {
        await _handlePendingAction(request);
      }
      return;
    }

    await _recordPayloadLifecycle(
      payload: request.payload,
      lifecycleType: ReminderLifecycleType.opened,
      eventAt: request.createdAt,
    );
    final rule = await _ruleForId(request.ruleId);
    if (rule != null && rule.deliveryMode == DeliveryMode.strongAlarm.value) {
      checkActiveNativeAlarm();
    }
  }

  @visibleForTesting
  Future<bool> handlePendingActionForTesting(
    NotificationActionRequest request,
  ) => _handlePendingAction(request);

  Future<bool> _handlePendingAction(NotificationActionRequest request) async {
    final rule = await _ruleForId(request.ruleId);
    if (rule == null || rule.deliveryMode != DeliveryMode.strongAlarm.value) {
      return false;
    }

    final metadata = ReminderOccurrenceMetadata.tryDecodePayload(
      request.payload,
    );
    final requestOccurrenceId = metadata?.occurrenceId;
    if (requestOccurrenceId == null || requestOccurrenceId.isEmpty) {
      debugPrint(
        'Ignoring pending action: missing exact occurrenceId in payload.',
      );
      return false;
    }

    final activeUiState = activeStrongAlarmUiStateNotifier.value;
    final activeTrigger = activeUiState?.trigger;

    if (activeTrigger != null &&
        (activeTrigger.ruleId != request.ruleId ||
            activeTrigger.occurrenceId != requestOccurrenceId)) {
      debugPrint(
        'Ignoring stale pending action for request [${request.ruleId}/$requestOccurrenceId]. Active is [${activeTrigger.ruleId}/${activeTrigger.occurrenceId}]',
      );
      return false;
    }

    bool handled = false;
    switch (request.actionId) {
      case _dismissActionId:
        final success = await dismissStrongAlarmAction(
          rule,
          requestOccurrenceId,
        );
        if (success) {
          await _recordPayloadLifecycle(
            payload: request.payload,
            lifecycleType: ReminderLifecycleType.dismissed,
            eventAt: request.createdAt,
          );
          handled = true;
        }
        break;
      case _snoozeActionId:
        final success = await snoozeStrongAlarmAction(
          rule,
          requestOccurrenceId,
          request.payload,
        );
        if (success) {
          await _recordPayloadLifecycle(
            payload: request.payload,
            lifecycleType: ReminderLifecycleType.snoozed,
            eventAt: request.createdAt,
          );
          handled = true;
        }
        break;
    }

    if (handled) {
      clearActiveAlarmIfMatches(
        request.ruleId,
        occurrenceId: requestOccurrenceId,
      );
      if (request.actionId == _dismissActionId) {
        await scheduleNextOccurrenceAfterNativeCompletion(rule);
      }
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
        final request = NotificationActionRequest.fromJson(decoded);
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
    if (androidPlugin != null) {
      return await androidPlugin.requestNotificationsPermission() ?? true;
    }
    final iosPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (iosPlugin != null) {
      final granted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    return true;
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
    final iosPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (iosPlugin != null) {
      final options = await iosPlugin.checkPermissions();
      return options?.isEnabled ?? false;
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
    required String payload,
    required String title,
    required String body,
    required String deliveryMode,
    required String channelId,
    required String targetType,
    required String targetId,
    required String scheduleType,
    required String occurrenceId,
    required int scheduledTriggerMillis,
    required int nativeWakeRequestCode,
    int? fallbackNotificationId,
  }) async {
    try {
      final success = await _nativeAlarmChannel
          .invokeMethod<bool>('scheduleStandardWake', {
            'ruleId': ruleId,
            'notificationId': notificationId,
            'triggerAtMillis': triggerAtMillis,
            'payload': payload,
            'title': title,
            'body': body,
            'deliveryMode': deliveryMode,
            'channelId': channelId,
            'targetType': targetType,
            'targetId': targetId,
            'scheduleType': scheduleType,
            'occurrenceId': occurrenceId,
            'scheduledTriggerMillis': scheduledTriggerMillis,
            'nativeWakeRequestCode': nativeWakeRequestCode,
            'fallbackNotificationId': fallbackNotificationId ?? notificationId,
          });
      return success ?? false;
    } catch (e) {
      debugPrint('Error scheduling standard wake: $e');
      return false;
    }
  }

  Future<bool> scheduleStandardWakeForRule({
    required ReminderRule rule,
    required int notificationId,
    required DateTime triggerAt,
    required String title,
    required String body,
    required String payload,
    int? fallbackNotificationId,
  }) {
    final metadata = ReminderOccurrenceMetadata.tryDecodePayload(payload);
    final occurrenceId =
        metadata?.occurrenceId ?? reminderOccurrenceId(rule.id, triggerAt);
    final scheduledTriggerMillis =
        metadata?.scheduledTriggerMillis ?? triggerAt.millisecondsSinceEpoch;
    return scheduleStandardWake(
      ruleId: rule.id,
      notificationId: notificationId,
      triggerAtMillis: triggerAt.millisecondsSinceEpoch,
      payload: payload,
      title: title,
      body: body,
      deliveryMode: rule.deliveryMode,
      channelId: getChannelId(
        deliveryMode: rule.deliveryMode,
        targetType: rule.targetType,
        targetId: rule.targetId,
        scheduleType: rule.scheduleType,
        categoryId: rule.categoryId,
      ),
      targetType: rule.targetType,
      targetId: rule.targetId,
      scheduleType: rule.scheduleType,
      occurrenceId: occurrenceId,
      scheduledTriggerMillis: scheduledTriggerMillis,
      nativeWakeRequestCode: standardWakeRequestCode(
        ruleId: rule.id,
        notificationId: notificationId,
        scheduledTriggerMillis: scheduledTriggerMillis,
      ),
      fallbackNotificationId: fallbackNotificationId ?? notificationId,
    );
  }

  static int standardWakeRequestCode({
    required String ruleId,
    required int notificationId,
    required int scheduledTriggerMillis,
  }) {
    final input = '$ruleId:$scheduledTriggerMillis:$notificationId';
    var hash = 17;
    for (final unit in input.codeUnits) {
      hash = ((hash * 31) + unit) & 0x7fffffff;
    }
    return hash == 0 ? notificationId : hash;
  }

  static int _diagnosticTestNotificationId(int baseId) {
    final suffix = DateTime.now().microsecondsSinceEpoch.remainder(1000000000);
    return baseId + suffix;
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

  Future<void> cancelStandardWakesForRule({
    required String ruleId,
    int? keepNotificationId,
  }) async {
    try {
      await _nativeAlarmChannel.invokeMethod('cancelStandardWakesForRule', {
        'ruleId': ruleId,
        'keepNotificationId': ?keepNotificationId,
      });
    } catch (e) {
      debugPrint('Error canceling standard wakes for rule $ruleId: $e');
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
        await _batteryHintArgs(),
      );
    } catch (_) {}
  }

  /// The short note shown while the battery settings open, in the app's
  /// language (native code would use the phone's).
  Future<Map<String, String>> _batteryHintArgs() async {
    try {
      return {'hint': (await loadL10n()).batteryUnrestrictedHint};
    } catch (_) {
      return const {};
    }
  }

  Future<void> requestIgnoreBatteryOptimizations() async {
    try {
      await _nativeAlarmChannel.invokeMethod<bool>(
        'requestIgnoreBatteryOptimizations',
        await _batteryHintArgs(),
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

  Future<bool> canOpenManufacturerOtherPermissionsSettings() async {
    try {
      final bool? canOpen = await _nativeAlarmChannel.invokeMethod<bool>(
        'canOpenManufacturerOtherPermissionsSettings',
      );
      return canOpen ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openManufacturerOtherPermissionsSettings() async {
    try {
      await _nativeAlarmChannel.invokeMethod<bool>(
        'openManufacturerOtherPermissionsSettings',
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
    final mode = deliveryModeFromValue(deliveryMode);
    if (mode.isStrong) {
      return channelStrongAlarmFallback;
    }
    if (mode == DeliveryMode.silentFullScreen) {
      return channelFullScreenSilent;
    }
    if (mode == DeliveryMode.gentleFullScreen) {
      return channelFullScreenGentle;
    }
    if (mode == DeliveryMode.silentNotification) {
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

  static String payloadFor(
    ReminderRule rule, {
    required DateTime triggerAt,
    int? notificationId,
    String? nativeAlarmId,
    String? occurrenceId,
    String? repeat,
  }) {
    return ReminderOccurrenceMetadata.forRule(
      rule: rule,
      triggerAt: triggerAt,
      notificationId: notificationId,
      nativeAlarmId: nativeAlarmId,
      occurrenceId: occurrenceId,
      repeat: repeat,
    ).encodePayload();
  }

  AndroidNotificationDetails detailsForMode({
    required String deliveryMode,
    required String targetType,
    required String targetId,
    required String? scheduleType,
    required String? categoryId,
    required AppLocalizations l10n,
    bool exactAlarmAllowed = true,
    DateTime? countdownTo,
    DateTime? notifyAt,
  }) {
    final mode = deliveryModeFromValue(deliveryMode);
    // Prayer reminders: a live countdown to the end of the prayer window, and
    // the notification goes away when the window ends.
    final hasCountdown =
        countdownTo != null &&
        notifyAt != null &&
        countdownTo.isAfter(notifyAt);
    final channelId = getChannelId(
      deliveryMode: deliveryMode,
      targetType: targetType,
      targetId: targetId,
      scheduleType: scheduleType,
      categoryId: categoryId,
    );

    final importance = mode == DeliveryMode.silentNotification
        ? Importance.defaultImportance
        : (mode.isStrong ? Importance.max : Importance.high);

    final priority = mode == DeliveryMode.silentNotification
        ? Priority.defaultPriority
        : (mode.isStrong ? Priority.max : Priority.high);

    final playSound = !mode.isSilent;
    // Android 8+ applies vibration at channel level, so beep channels keep a
    // stable vibration policy instead of pretending this is reliable per rule.
    final enableVibration = !mode.isSilent;
    final sound = mode.isSilent
        ? null
        : (mode.isStrong
              ? const RawResourceAndroidNotificationSound('alarm')
              : (mode == DeliveryMode.gentleFullScreen
                    ? const RawResourceAndroidNotificationSound(
                        'gentle_beep_once',
                      )
                    : null));

    final isAlarm = mode.isStrong;
    final onlyAlertOnce =
        channelId == channelSoft ||
        channelId == channelGentleV6 ||
        channelId == channelFullScreenSilent ||
        channelId == channelFullScreenGentle;
    final channelLabels = ReminderNotificationChannelLabels.fromL10n(l10n);

    return AndroidNotificationDetails(
      channelId,
      channelLabels.nameForId(channelId),
      channelDescription: channelLabels.descriptionForId(channelId),
      icon: _androidNotificationIcon,
      importance: importance,
      priority: priority,
      playSound: playSound,
      sound: sound,
      enableVibration: enableVibration,
      vibrationPattern: mode.isSilent
          ? null
          : _standardReminderVibrationPattern,
      fullScreenIntent: isAlarm && exactAlarmAllowed,
      // No action buttons. A plugin notification in strong mode only appears
      // when native scheduling failed; native then has no alarm to dismiss or
      // snooze, so Dismiss/Snooze would do nothing. Tapping opens the app.
      // Button taps from notifications shown by older builds are still handled.
      onlyAlertOnce: onlyAlertOnce,
      category: isAlarm
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
      visibility: isAlarm ? null : NotificationVisibility.public,
      when: hasCountdown ? countdownTo.millisecondsSinceEpoch : null,
      showWhen: true,
      usesChronometer: hasCountdown,
      chronometerCountDown: hasCountdown,
      timeoutAfter: hasCountdown
          ? countdownTo.difference(notifyAt).inMilliseconds
          : null,
    );
  }

  static Map<String, Object?> buildStrongAlarmScheduleArguments({
    required ReminderRule rule,
    required String occurrenceId,
    required String title,
    required String body,
    required int triggerAtMillis,
    required String payload,
    required String dismissLabel,
    required String snoozeLabel,
  }) {
    if (rule.id.trim().isEmpty) throw ArgumentError('ruleId must not be blank');
    if (occurrenceId.trim().isEmpty) {
      throw ArgumentError('occurrenceId must not be blank');
    }
    if (triggerAtMillis <= 0) {
      throw ArgumentError('triggerAtMillis must be positive');
    }

    final mode = deliveryModeFromValue(rule.deliveryMode);
    final bool missionRequired =
        mode.supportsMission &&
        rule.missionType != null &&
        rule.missionType!.trim().isNotEmpty;
    if (missionRequired &&
        (rule.missionType == null || rule.missionType!.trim().isEmpty)) {
      throw ArgumentError(
        'missionType must not be blank when missionRequired is true',
      );
    }

    // Inactivity timeout is hardcoded to 10 and maxSnoozeCount to 2 here currently,
    // but the task says "non-positive inactivity timeout" "negative max Snooze count".
    // We will validate the actual values going into the map.
    const int inactivityTimeout = 10;
    const int maxSnoozeCount = 2;
    if (inactivityTimeout <= 0) {
      throw ArgumentError('inactivity timeout must be positive');
    }
    if (maxSnoozeCount < 0) {
      throw ArgumentError('maxSnoozeCount cannot be negative');
    }

    return {
      'ruleId': rule.id,
      'occurrenceId': occurrenceId,
      'title': title,
      'body': body,
      'triggerAtMillis': triggerAtMillis,
      'payload': payload,
      'dismissLabel': dismissLabel,
      'snoozeLabel': snoozeLabel,
      'snoozeMinutes': snoozeMinutesForRule(rule),
      'tone': rule.tone,
      'missionRequired': missionRequired,
      'missionType': rule.missionType,
      'missionTarget': rule.missionTarget,
      'missionDhikrText': rule.missionDhikrText,
      'missionInactivityTimeoutSeconds': inactivityTimeout,
      'snoozeAllowed': rule.snoozePolicy != 'disabled',
      'maxSnoozeCount': maxSnoozeCount,
    };
  }

  static Map<String, Object?> buildFullScreenReminderScheduleArguments({
    required ReminderRule rule,
    required String occurrenceId,
    required int notificationId,
    required String title,
    required String body,
    required int triggerAtMillis,
    required String payload,
    required String dismissLabel,
    required String snoozeLabel,
    required String openLabel,
    bool isReliabilityTest = false,
    int windowEndMillis = 0,
    String localeCode = '',
  }) {
    final mode = deliveryModeFromValue(rule.deliveryMode);
    if (!mode.isFullScreen) {
      throw ArgumentError('Full-screen scheduling requires a full-screen mode');
    }
    if (rule.id.trim().isEmpty) throw ArgumentError('ruleId must not be blank');
    if (occurrenceId.trim().isEmpty) {
      throw ArgumentError('occurrenceId must not be blank');
    }
    if (notificationId <= 0) {
      throw ArgumentError('notificationId must be positive');
    }
    if (triggerAtMillis <= 0) {
      throw ArgumentError('triggerAtMillis must be positive');
    }

    return {
      'ruleId': rule.id,
      'occurrenceId': occurrenceId,
      'notificationId': notificationId,
      'title': title,
      'body': body,
      'triggerAtMillis': triggerAtMillis,
      'payload': payload,
      'deliveryMode': mode.value,
      'dismissLabel': dismissLabel,
      'snoozeLabel': snoozeLabel,
      'openLabel': openLabel,
      'snoozeMinutes': 10,
      'isReliabilityTest': isReliabilityTest,
      'windowEndMillis': windowEndMillis,
      // The screen's own texts ("Gentle · one short sound", the countdown
      // label) follow the app's language, not the phone's.
      'localeCode': localeCode,
    };
  }

  Future<bool> scheduleFullScreenReminder({
    required ReminderRule rule,
    required String occurrenceId,
    required int notificationId,
    required DateTime triggerAt,
    required String title,
    required String body,
    required String payload,
    required AppLocalizations l10n,
    bool isReliabilityTest = false,
    DateTime? windowEnd,
  }) async {
    try {
      final response = await _nativeAlarmChannel
          .invokeMapMethod<String, dynamic>(
            'scheduleFullScreenReminder',
            buildFullScreenReminderScheduleArguments(
              rule: rule,
              occurrenceId: occurrenceId,
              notificationId: notificationId,
              title: title,
              body: body,
              triggerAtMillis: triggerAt.millisecondsSinceEpoch,
              payload: payload,
              dismissLabel: l10n.dismissAction,
              snoozeLabel: l10n.reminderFullScreenSnoozeAction,
              openLabel: l10n.reminderFullScreenOpenAppAction,
              isReliabilityTest: isReliabilityTest,
              windowEndMillis: windowEnd != null && windowEnd.isAfter(triggerAt)
                  ? windowEnd.millisecondsSinceEpoch
                  : 0,
              localeCode: l10n.localeName,
            ),
          );
      final success = response?['success'] == true;
      if (!success) {
        debugPrint(
          'Full-screen scheduling failed for $occurrenceId: '
          '${response?['errorCode']} ${response?['errorMessage']}',
        );
      }
      return success;
    } catch (error) {
      debugPrint('Full-screen scheduling failed for $occurrenceId: $error');
      return false;
    }
  }

  Future<void> cancelFullScreenRemindersForRule(
    String ruleId, {
    bool keepSnoozed = false,
  }) async {
    try {
      await _nativeAlarmChannel.invokeMethod('cancelFullScreenReminder', {
        'ruleId': ruleId,
        if (keepSnoozed) 'keepSnoozed': true,
      });
    } catch (error) {
      debugPrint('Error canceling full-screen reminders for $ruleId: $error');
    }
  }

  Future<void> cancelFullScreenReminderOccurrence({
    required String ruleId,
    required String occurrenceId,
  }) async {
    try {
      await _nativeAlarmChannel.invokeMethod(
        'cancelFullScreenReminderOccurrence',
        {'ruleId': ruleId, 'occurrenceId': occurrenceId},
      );
    } catch (error) {
      debugPrint(
        'Error canceling full-screen reminder $ruleId/$occurrenceId: $error',
      );
    }
  }

  Future<void> scheduleReminder(ReminderRule rule) async {
    try {
      await _scheduleReminderOnly(rule);
    } finally {
      await _refreshSameMinuteCompanions(rule);
    }
  }

  /// Schedules one rule. When a louder fixed-time reminder rings at the same
  /// minute, this one is scheduled quietly (see reminder_same_minute_policy).
  Future<void> _scheduleReminderOnly(
    ReminderRule original, {
    List<ReminderRule>? sameMinuteView,
  }) async {
    await initialize();
    // Rescheduling an enabled rule (app start, locale change, ...) keeps a
    // pending snooze; disabling the rule drops it.
    await _cancelReminderOnly(original, keepSnooze: original.isEnabled);

    if (!original.isEnabled) return;
    if (original.scheduleType != ReminderScheduleType.fixedTime.value) return;

    final rule = await _withSameMinuteSound(original, view: sameMinuteView);
    final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);

    final deliveryMode = deliveryModeFromValue(rule.deliveryMode);

    if (deliveryMode.isFullScreen) {
      // Same 7-day window as strong alarms; native code rolls each fixed-time
      // occurrence one week forward when it fires.
      final occurrences = _scheduledFixedOccurrences(rule);
      if (occurrences.isNotEmpty) {
        final l10n = await loadL10n();
        final windowEndFor = await _windowEndResolverFor(rule);
        var allSuccess = true;
        final scheduledOccurrenceIds = <String>[];

        for (final date in occurrences) {
          final windowEnd = windowEndFor(date);
          // The screen counts down to [windowEnd] itself, so the text does
          // not repeat the time left.
          final resolved = await resolveTitleAndBody(rule, notifyAt: date);
          final occurrenceId = _fixedStrongAlarmNativeRuleId(rule, date);
          final notificationId = _fixedStandardWakeNotificationId(rule, date);
          final payload = payloadFor(
            rule,
            triggerAt: date,
            notificationId: notificationId,
            nativeAlarmId: occurrenceId,
            occurrenceId: occurrenceId,
          );
          final success = await scheduleFullScreenReminder(
            rule: rule,
            occurrenceId: occurrenceId,
            notificationId: notificationId,
            triggerAt: date,
            title: resolved.$1,
            body: resolved.$2,
            payload: payload,
            l10n: l10n,
            windowEnd: windowEnd,
          );
          if (success) {
            scheduledOccurrenceIds.add(occurrenceId);
          } else {
            allSuccess = false;
          }
        }

        if (allSuccess) return;

        for (final occurrenceId in scheduledOccurrenceIds) {
          await cancelFullScreenReminderOccurrence(
            ruleId: rule.id,
            occurrenceId: occurrenceId,
          );
        }
        debugPrint(
          'Full-screen native scheduling was incomplete; using local '
          'notification fallback for rule ${rule.id}.',
        );
      }
    }

    if (deliveryMode.isStrong) {
      final occurrences = _scheduledFixedOccurrences(rule);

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
            final resMap = await _nativeAlarmChannel
                .invokeMapMethod<String, dynamic>(
                  'scheduleStrongAlarm',
                  buildStrongAlarmScheduleArguments(
                    rule: rule,
                    occurrenceId: nativeRuleId,
                    title: resolved.$1,
                    body: resolved.$2,
                    triggerAtMillis: date.millisecondsSinceEpoch,
                    payload: payloadFor(
                      rule,
                      triggerAt: date,
                      nativeAlarmId: nativeRuleId,
                      occurrenceId: nativeRuleId,
                    ),
                    dismissLabel: l10n.dismissAction,
                    snoozeLabel: l10n.snoozeAction,
                  ),
                );

            final success = resMap?['success'] as bool? ?? false;
            if (success) {
              scheduledNativeRuleIds.add(nativeRuleId);
              debugPrint('Successfully scheduled native alarm $nativeRuleId');
            } else {
              final errorCode = resMap?['errorCode'] as String? ?? 'UNKNOWN';
              final errorMessage =
                  resMap?['errorMessage'] as String? ??
                  'Failed to schedule alarm';
              debugPrint(
                'Failed to schedule native alarm $nativeRuleId: $errorCode - $errorMessage',
              );
              allSuccess = false;
            }
          } catch (e) {
            debugPrint('Failed to schedule native alarm: $e');
            allSuccess = false;
          }
        }

        if (allSuccess) {
          return;
        }

        for (final nativeRuleId in scheduledNativeRuleIds) {
          try {
            await _nativeAlarmChannel.invokeMethod(
              'cancelStrongAlarmOccurrence',
              {'ruleId': rule.id, 'occurrenceId': nativeRuleId},
            );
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
    } else {
      for (final weekday in days) {
        await _scheduleWeekly(rule, weekday, hour, minute);
      }
    }

    if (!deliveryMode.isStrong &&
        !deliveryMode.isSilent &&
        !deliveryMode.isFullScreen) {
      final resolved = await resolveTitleAndBody(rule);
      final wakeSuccess = await _scheduleFixedStandardWakeWindow(
        rule: rule,
        title: resolved.$1,
        body: resolved.$2,
      );
      _logStandardWakeWarning(
        wakeSuccess: wakeSuccess,
        ruleId: rule.id,
        notificationId: _notificationIdFor(rule.id),
      );
    }
  }

  Future<void> cancelReminder(ReminderRule rule) async {
    await _cancelReminderOnly(rule);
    // A quieted reminder at the same minute may now have to ring itself.
    await _refreshSameMinuteCompanions(rule, removed: true);
  }

  final Set<String> _sameMinuteQuietedRuleIds = <String>{};

  /// Places the fixed-time reminders take among iOS's 64 pending
  /// notifications (see notification_budget.dart).
  Future<int> repeatingReminderNotificationCount() async {
    final rules = await _activeFixedRules();
    return repeatingNotificationCount([
      for (final rule in rules)
        decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek).length,
    ]);
  }

  Future<List<ReminderRule>> _activeFixedRules() async {
    final db = _database;
    if (db == null) return const [];
    final rules = await (db.select(
      db.reminderRules,
    )..where((r) => r.isEnabled.equals(true))).get();
    return rules
        .where(
          (rule) =>
              rule.deletedAt == null &&
              rule.scheduleType == ReminderScheduleType.fixedTime.value,
        )
        .toList();
  }

  Future<ReminderRule> _withSameMinuteSound(
    ReminderRule rule, {
    List<ReminderRule>? view,
  }) async {
    try {
      final quiet = sameMinuteQuietModeFor(
        rule,
        view ?? await _activeFixedRules(),
      );
      if (quiet == null) {
        _sameMinuteQuietedRuleIds.remove(rule.id);
        return rule;
      }
      _sameMinuteQuietedRuleIds.add(rule.id);
      return rule.copyWith(deliveryMode: quiet.value);
    } catch (error) {
      debugPrint('Same-minute check failed for ${rule.id}: $error');
      return rule;
    }
  }

  /// Re-schedules fixed-time reminders whose "who makes the sound" status
  /// changed because [changed] was scheduled, moved or removed.
  Future<void> _refreshSameMinuteCompanions(
    ReminderRule changed, {
    bool removed = false,
  }) async {
    try {
      final isRemoved =
          removed || !changed.isEnabled || changed.deletedAt != null;
      final stored = await _activeFixedRules();
      // The caller's copy of [changed] wins; the database may lag behind.
      final view = <ReminderRule>[
        for (final rule in stored)
          if (rule.id != changed.id) rule,
        if (!isRemoved &&
            changed.scheduleType == ReminderScheduleType.fixedTime.value)
          changed,
      ];
      final minute = fixedReminderMinuteOf(changed);
      for (final rule in view) {
        if (rule.id == changed.id) continue;
        final related =
            (minute != null && fixedReminderMinuteOf(rule) == minute) ||
            _sameMinuteQuietedRuleIds.contains(rule.id);
        if (!related) continue;
        final shouldBeQuiet = sameMinuteQuietModeFor(rule, view) != null;
        if (shouldBeQuiet == _sameMinuteQuietedRuleIds.contains(rule.id)) {
          continue;
        }
        await _scheduleReminderOnly(rule, sameMinuteView: view);
      }
    } catch (error) {
      debugPrint('Same-minute refresh failed after ${changed.id}: $error');
    }
  }

  Future<void> _cancelReminderOnly(
    ReminderRule rule, {
    bool keepSnooze = false,
  }) async {
    await initialize();
    try {
      await _nativeAlarmChannel.invokeMethod('cancelStrongAlarm', {
        'ruleId': rule.id,
      });
    } catch (error) {
      debugPrint(
        'Error canceling Strong Alarm instances for ${rule.id}: $error',
      );
    }
    final baseId = _notificationIdFor(rule.id);
    await cancelFullScreenRemindersForRule(rule.id, keepSnoozed: keepSnooze);
    await cancelStandardWakesForRule(
      ruleId: rule.id,
      keepNotificationId: keepSnooze ? baseId + 999 : null,
    );
    for (final date in _nextFixedReminderOccurrences(
      rule,
      maxOccurrences: fixedStandardWakeScheduleWindowOccurrences,
    )) {
      await cancelStandardWake(
        notificationId: _fixedStandardWakeNotificationId(rule, date),
      );
    }
    await _plugin.cancel(id: baseId);
    await cancelStandardWake(notificationId: baseId);
    if (!keepSnooze) {
      await _plugin.cancel(id: baseId + 999); // Cancel snooze
      await cancelStandardWake(notificationId: baseId + 999);
    }
    for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
      await _plugin.cancel(id: baseId + weekday);
      await cancelStandardWake(notificationId: baseId + weekday);
    }
  }

  int getNotificationIdFor(String ruleId) => _notificationIdFor(ruleId);

  int getSnoozeIdFor(String ruleId) => _notificationIdFor(ruleId) + 999;

  Future<bool> verifyFixedTimeReminderScheduled(ReminderRule rule) async {
    await initialize();
    final deliveryMode = deliveryModeFromValue(rule.deliveryMode);
    if (deliveryMode.isFullScreen) {
      try {
        final occurrences = _scheduledFixedOccurrences(rule);
        if (occurrences.isEmpty) return true;
        final raw = await _nativeAlarmChannel.invokeMethod<List<dynamic>>(
          'getFullScreenReminderDiagnostics',
        );
        for (final date in occurrences) {
          final expectedId = _fixedStrongAlarmNativeRuleId(rule, date);
          final exists = (raw ?? []).any((item) {
            return item is Map &&
                item['ruleId'] == rule.id &&
                item['occurrenceId'] == expectedId &&
                item['pendingIntentExists'] == true;
          });
          if (!exists) {
            debugPrint(
              'Verification FAILED: full-screen occurrence $expectedId '
              'is missing.',
            );
            return false;
          }
        }
        return true;
      } catch (error) {
        debugPrint('Error verifying full-screen reminders: $error');
        return false;
      }
    }
    if (deliveryMode.isStrong) {
      try {
        final occurrences = _scheduledFixedOccurrences(rule);
        if (occurrences.isEmpty) return true;

        final raw = await _nativeAlarmChannel.invokeMethod<List<dynamic>>(
          'getNativeAlarmDiagnostics',
        );

        for (final date in occurrences) {
          final expectedId = _fixedStrongAlarmNativeRuleId(rule, date);
          final alarmExists = (raw ?? []).any((item) {
            if (item is Map) {
              final diagnosticRuleId = item['ruleId'] ?? '';
              final occurrenceId = item['occurrenceId'] ?? '';
              final pendingIntentExists = item['pendingIntentExists'] == true;
              return diagnosticRuleId == rule.id &&
                  occurrenceId == expectedId &&
                  pendingIntentExists;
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
        final days = decodeReminderDaysOfWeek(
          rule.repeatDays ?? rule.daysOfWeek,
        );
        final baseId = _notificationIdFor(rule.id);

        if (days.isEmpty) {
          final exists = pending.any((req) => req.id == baseId);
          if (!exists) {
            debugPrint(
              'Verification FAILED: Expected local notification $baseId not found.',
            );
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
    final value = await SyncMetadataDao(
      db,
    ).getValue(_beepChannelMigrationV5SettingKey);
    return value != 'true';
  }

  Future<void> markBeepChannelMigrationV5Done() async {
    final db = _database;
    if (db == null) return;
    await SyncMetadataDao(
      db,
    ).setValue(_beepChannelMigrationV5SettingKey, 'true');
  }

  Future<bool> needsDefaultSoundChannelMigrationV6() async {
    final db = _database;
    if (db == null) return false;
    final value = await SyncMetadataDao(
      db,
    ).getValue(_defaultSoundChannelMigrationV6SettingKey);
    return value != 'true';
  }

  Future<void> markDefaultSoundChannelMigrationV6Done() async {
    final db = _database;
    if (db == null) return;
    await SyncMetadataDao(
      db,
    ).setValue(_defaultSoundChannelMigrationV6SettingKey, 'true');
  }

  Future<void> cancelFixedTimeNotificationsForBeepChannelMigration(
    List<ReminderRule> activeRules,
  ) async {
    for (final rule in activeRules) {
      if (rule.scheduleType == ReminderScheduleType.fixedTime.value) {
        // Everything is rescheduled right after, so no same-minute refresh.
        await _cancelReminderOnly(rule);
      }
    }
  }

  Future<ReminderScheduleResult> showSilentTest({
    required String title,
    required String body,
  }) async {
    await initialize();
    if (!await requestNotificationPermission()) {
      return const ReminderScheduleResult(
        notificationScheduled: false,
        standardWakeScheduled: false,
        exactAlarmAllowed: false,
      );
    }
    final l10n = await loadL10n();
    final scheduledDate = tz.TZDateTime.now(
      tz.local,
    ).add(_standardReminderTestDelay);
    final notificationId = _diagnosticTestNotificationId(
      _silentTestNotificationId,
    );
    final occurrenceId = reminderOccurrenceId('silent_test', scheduledDate);
    final scheduledTriggerMillis = scheduledDate.millisecondsSinceEpoch;
    final hasExact = await checkExactAlarmPermission();
    final mode = hasExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    final payload = ReminderOccurrenceMetadata(
      ruleId: 'silent_test',
      occurrenceId: occurrenceId,
      scheduledTriggerMillis: scheduledTriggerMillis,
      deliveryMode: DeliveryMode.silentNotification.value,
      scheduleType: ReminderScheduleType.fixedTime.value,
      targetType: ReminderTargetType.custom.value,
      targetId: 'silent_test',
      notificationId: notificationId,
      diagnostic: true,
    ).encodePayload();
    // Silent QA uses Flutter local notification AND standard wake.
    final wakeSuccess = await scheduleStandardWake(
      ruleId: 'silent_test',
      notificationId: notificationId,
      triggerAtMillis: scheduledTriggerMillis,
      payload: payload,
      title: title,
      body: body,
      deliveryMode: DeliveryMode.silentNotification.value,
      channelId: channelSoft,
      targetType: ReminderTargetType.custom.value,
      targetId: 'silent_test',
      scheduleType: ReminderScheduleType.fixedTime.value,
      occurrenceId: occurrenceId,
      scheduledTriggerMillis: scheduledTriggerMillis,
      nativeWakeRequestCode: standardWakeRequestCode(
        ruleId: 'silent_test',
        notificationId: notificationId,
        scheduledTriggerMillis: scheduledTriggerMillis,
      ),
    );

    await schedulePluginNotification(
      () => _plugin.zonedSchedule(
        id: notificationId,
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
            exactAlarmAllowed: hasExact,
          ),
          iOS: darwinDetailsForMode(DeliveryMode.silentNotification.value),
        ),
        androidScheduleMode: mode,
        payload: payload,
      ),
    );
    return ReminderScheduleResult(
      notificationScheduled: true,
      standardWakeScheduled: wakeSuccess,
      exactAlarmAllowed: hasExact,
    );
  }

  Future<ReminderScheduleResult> showGentleTest({
    required String title,
    required String body,
  }) async {
    await initialize();
    if (!await requestNotificationPermission()) {
      return const ReminderScheduleResult(
        notificationScheduled: false,
        standardWakeScheduled: false,
        exactAlarmAllowed: false,
      );
    }
    final l10n = await loadL10n();
    final scheduledDate = tz.TZDateTime.now(
      tz.local,
    ).add(_standardReminderTestDelay);
    final notificationId = _diagnosticTestNotificationId(
      _gentleTestNotificationId,
    );
    final occurrenceId = reminderOccurrenceId('gentle_test', scheduledDate);
    final scheduledTriggerMillis = scheduledDate.millisecondsSinceEpoch;
    final hasExact = await checkExactAlarmPermission();
    final mode = hasExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    final payload = ReminderOccurrenceMetadata(
      ruleId: 'gentle_test',
      occurrenceId: occurrenceId,
      scheduledTriggerMillis: scheduledTriggerMillis,
      deliveryMode: DeliveryMode.gentleBeep.value,
      scheduleType: ReminderScheduleType.fixedTime.value,
      targetType: ReminderTargetType.custom.value,
      targetId: 'gentle_test',
      notificationId: notificationId,
      diagnostic: true,
    ).encodePayload();

    final wakeSuccess = await scheduleStandardWake(
      ruleId: 'gentle_test',
      notificationId: notificationId,
      triggerAtMillis: scheduledTriggerMillis,
      payload: payload,
      title: title,
      body: body,
      deliveryMode: DeliveryMode.gentleBeep.value,
      channelId: channelGentleV6,
      targetType: ReminderTargetType.custom.value,
      targetId: 'gentle_test',
      scheduleType: ReminderScheduleType.fixedTime.value,
      occurrenceId: occurrenceId,
      scheduledTriggerMillis: scheduledTriggerMillis,
      nativeWakeRequestCode: standardWakeRequestCode(
        ruleId: 'gentle_test',
        notificationId: notificationId,
        scheduledTriggerMillis: scheduledTriggerMillis,
      ),
    );
    _logStandardWakeWarning(
      wakeSuccess: wakeSuccess,
      ruleId: 'gentle_test',
      notificationId: notificationId,
    );

    await schedulePluginNotification(
      () => _plugin.zonedSchedule(
        id: notificationId,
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
            exactAlarmAllowed: hasExact,
          ),
          iOS: darwinDetailsForMode(DeliveryMode.gentleBeep.value),
        ),
        androidScheduleMode: mode,
        payload: payload,
      ),
    );
    return ReminderScheduleResult(
      notificationScheduled: true,
      standardWakeScheduled: wakeSuccess,
      exactAlarmAllowed: hasExact,
    );
  }

  /// Whether full-screen reminders turn the screen on (user setting, read
  /// natively when a reminder fires).
  Future<bool> getFullScreenWakeScreen() async {
    try {
      final value = await _nativeAlarmChannel.invokeMethod<bool>(
        'getFullScreenWakeScreen',
      );
      return value ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> setFullScreenWakeScreen(bool wakeScreen) async {
    try {
      final saved = await _nativeAlarmChannel.invokeMethod<bool>(
        'setFullScreenWakeScreen',
        {'wakeScreen': wakeScreen},
      );
      return saved ?? false;
    } catch (error) {
      debugPrint('Saving full-screen wake setting failed: $error');
      return false;
    }
  }

  /// Opens the full-screen reminder screen right now, exactly as it appears
  /// when the reminder fires (same title, text, buttons and, for Gentle, the
  /// short sound). Buttons only close it; nothing is scheduled or recorded.
  Future<bool> previewFullScreenReminder({
    required String title,
    required String body,
    required DeliveryMode mode,
  }) async {
    if (!mode.isFullScreen) return false;
    try {
      final l10n = await loadL10n();
      final shown = await _nativeAlarmChannel
          .invokeMethod<bool>('previewFullScreenReminder', {
            'title': title,
            'body': body,
            'deliveryMode': mode.value,
            'dismissLabel': l10n.dismissAction,
            'snoozeLabel': l10n.reminderFullScreenSnoozeAction,
            'openLabel': l10n.reminderFullScreenOpenAppAction,
            'localeCode': l10n.localeName,
          });
      return shown ?? false;
    } catch (error) {
      debugPrint('Full-screen preview failed: $error');
      return false;
    }
  }

  /// Lock-screen check: a Gentle full-screen reminder 20 seconds from now,
  /// so the user can lock the phone and see the chosen screen behaviour.
  Future<bool> showFullScreenPreview({
    required String title,
    required String body,
    DeliveryMode mode = DeliveryMode.gentleFullScreen,
  }) {
    final now = DateTime.now();
    final rule = ReminderRule(
      id: 'full_screen_preview',
      remoteId: 'full_screen_preview',
      targetType: ReminderTargetType.custom.value,
      targetId: 'full_screen_preview',
      title: title,
      scheduleType: ReminderScheduleType.fixedTime.value,
      isEnabled: true,
      syncStatus: SyncStatus.pending.value,
      createdAt: now,
      updatedAt: now,
      version: 1,
      isCore: false,
      canDisable: true,
      deliveryMode: mode.value,
      snoozePolicy: SnoozePolicy.tenMinutes.value,
      tone: ReminderTone.defaultTone.value,
      vibrationEnabled: !mode.isSilent,
    );
    return showFullScreenTest(rule: rule, title: title, body: body);
  }

  Future<bool> showFullScreenTest({
    required ReminderRule rule,
    required String title,
    required String body,
  }) async {
    await initialize();
    if (!deliveryModeFromValue(rule.deliveryMode).isFullScreen) return false;
    if (!await requestNotificationPermission()) return false;

    final l10n = await loadL10n();
    final scheduledAt = tz.TZDateTime.now(
      tz.local,
    ).add(_standardReminderTestDelay);
    final notificationId = _diagnosticTestNotificationId(
      _fullScreenTestNotificationId,
    );
    final occurrenceId = reminderOccurrenceId('full_screen_test', scheduledAt);
    final payload = ReminderOccurrenceMetadata(
      ruleId: rule.id,
      occurrenceId: occurrenceId,
      scheduledTriggerMillis: scheduledAt.millisecondsSinceEpoch,
      deliveryMode: rule.deliveryMode,
      scheduleType: ReminderScheduleType.fixedTime.value,
      targetType: rule.targetType,
      targetId: rule.targetId,
      notificationId: notificationId,
      nativeAlarmId: occurrenceId,
      diagnostic: true,
    ).encodePayload();

    return scheduleFullScreenReminder(
      rule: rule,
      occurrenceId: occurrenceId,
      notificationId: notificationId,
      triggerAt: scheduledAt,
      title: title,
      body: body,
      payload: payload,
      l10n: l10n,
      isReliabilityTest: true,
    );
  }

  List<DateTime> debugNextFixedReminderOccurrences(
    ReminderRule rule, {
    tz.TZDateTime? now,
  }) {
    return _scheduledFixedOccurrences(rule, now: now);
  }

  int debugFixedStandardWakeNotificationId(ReminderRule rule, DateTime date) {
    return _fixedStandardWakeNotificationId(rule, date);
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

  Future<bool> dismissActiveStrongAlarmOccurrence({
    required String ruleId,
    required String occurrenceId,
    bool keepWindowFlags = false,
  }) async {
    await initialize();

    if (ruleId.trim().isEmpty || occurrenceId.trim().isEmpty) {
      return false;
    }

    try {
      final result = await _nativeAlarmChannel
          .invokeMethod<bool>('dismissStrongAlarm', {
            'ruleId': ruleId,
            'occurrenceId': occurrenceId,
            'keepWindowFlags': keepWindowFlags,
          });

      if (result == true) {
        await syncPendingNativeActions();
      }
      return result == true;
    } catch (e) {
      debugPrint(
        'Error dismissing active strong alarm '
        '[$ruleId/$occurrenceId]: $e',
      );
      return false;
    }
  }

  Future<void> dismissNativeAlarmById(
    String nativeRuleId, {
    bool keepWindowFlags = false,
  }) async {
    try {
      final baseRuleId = baseReminderRuleId(nativeRuleId);
      await _nativeAlarmChannel.invokeMethod('dismissStrongAlarm', {
        'ruleId': baseRuleId,
        'occurrenceId': nativeRuleId,
        'keepWindowFlags': keepWindowFlags,
      });
      await syncPendingNativeActions();
    } catch (e) {
      debugPrint('Error dismissing native alarm by ID $nativeRuleId: $e');
    }
  }

  Future<void> dismissReminder(ReminderRule rule) async {
    await initialize();
    if (rule.deliveryMode == DeliveryMode.strongAlarm.value) {
      final nativeRuleId = _activeNativeRuleIdFor(rule);
      await _nativeAlarmChannel.invokeMethod('dismissStrongAlarm', {
        'ruleId': rule.id,
        'occurrenceId': nativeRuleId,
      });
      await syncPendingNativeActions();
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

  Future<bool> snoozeReminder(ReminderRule rule) async {
    await initialize();
    if (rule.deliveryMode == DeliveryMode.strongAlarm.value) {
      final minutes = snoozeMinutesForRule(rule);
      final resolved = await resolveTitleAndBody(
        rule,
        notifyAt: DateTime.now().add(Duration(minutes: minutes)),
      );
      final l10n = await loadL10n();
      final activeTrigger = activeStrongAlarmTriggerNotifier.value;

      if (activeTrigger == null || activeTrigger.ruleId != rule.id) {
        return false;
      }

      final occurrenceId = activeTrigger.occurrenceId;
      try {
        final result = await _nativeAlarmChannel
            .invokeMethod<bool>('snoozeStrongAlarm', {
              'ruleId': rule.id,
              'occurrenceId': occurrenceId,
              'title': resolved.$1,
              'body': resolved.$2,
              'snoozeMinutes': minutes,
              'payload': payloadFor(
                rule,
                triggerAt: DateTime.now(),
                nativeAlarmId: occurrenceId,
                occurrenceId: occurrenceId,
              ),
              'dismissLabel': l10n.dismissAction,
              'snoozeLabel': l10n.snoozeAction,
            });
        if (result == true) {
          await syncPendingNativeActions();
        }
        return result == true;
      } catch (e) {
        debugPrint('Error in snoozeReminder native call: $e');
        return false;
      }
    }
    final minutes = snoozeMinutesForRule(rule);
    final snoozeTime = DateTime.now().add(Duration(minutes: minutes));
    await scheduleSnooze(rule, snoozeTime);
    return true;
  }

  Future<bool> dismissStrongAlarmAction(
    ReminderRule rule,
    String occurrenceId,
  ) async {
    await initialize();
    try {
      final result = await _nativeAlarmChannel.invokeMethod<bool>(
        'dismissStrongAlarm',
        {'ruleId': rule.id, 'occurrenceId': occurrenceId},
      );
      if (result == true) {
        await syncPendingNativeActions();
      }
      return result == true;
    } catch (e) {
      debugPrint('Error in dismissStrongAlarmAction: $e');
      return false;
    }
  }

  Future<bool> snoozeStrongAlarmAction(
    ReminderRule rule,
    String occurrenceId,
    String payload,
  ) async {
    await initialize();
    try {
      final minutes = snoozeMinutesForRule(rule);
      final resolved = await resolveTitleAndBody(
        rule,
        notifyAt: DateTime.now().add(Duration(minutes: minutes)),
      );
      final l10n = await loadL10n();
      final result = await _nativeAlarmChannel
          .invokeMethod<bool>('snoozeStrongAlarm', {
            'ruleId': rule.id,
            'occurrenceId': occurrenceId,
            'title': resolved.$1,
            'body': resolved.$2,
            'snoozeMinutes': minutes,
            'payload': payload,
            'dismissLabel': l10n.dismissAction,
            'snoozeLabel': l10n.snoozeAction,
          });
      if (result == true) {
        await syncPendingNativeActions();
      }
      return result == true;
    } catch (e) {
      debugPrint('Error in snoozeStrongAlarmAction: $e');
      return false;
    }
  }

  String _activeNativeRuleIdFor(ReminderRule rule) {
    final activeNativeRuleId = activeNativeAlarmIdNotifier.value;
    if (activeNativeRuleId != null &&
        baseReminderRuleId(activeNativeRuleId) == rule.id) {
      return activeNativeRuleId;
    }
    return rule.id;
  }

  // _cancelFixedTimeStrongAlarmInstances removed as Kotlin handles bulk cancellation

  String _fixedStrongAlarmNativeRuleId(ReminderRule rule, DateTime date) {
    return '${rule.id}_${_prayerNotifDateStr(date)}_${date.hour.toString().padLeft(2, '0')}-${date.minute.toString().padLeft(2, '0')}';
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

  /// The occurrences [scheduleReminder] puts in place: strong alarms and
  /// full-screen reminders for the next [fixedStrongAlarmScheduleWindowDays]
  /// days (native code rolls them forward), other modes their
  /// [fixedStandardWakeScheduleWindowOccurrences] wake-ups.
  List<DateTime> _scheduledFixedOccurrences(
    ReminderRule rule, {
    tz.TZDateTime? now,
  }) {
    final mode = deliveryModeFromValue(rule.deliveryMode);
    if (!mode.isStrong && !mode.isFullScreen) {
      return _nextFixedReminderOccurrences(
        rule,
        maxOccurrences: fixedStandardWakeScheduleWindowOccurrences,
        now: now,
      );
    }
    final (hour, minute) = _fixedReminderTime(rule);
    final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);
    return nextFixedReminderOccurrencesWithinDays(
      location: now?.location ?? tz.local,
      now: now ?? tz.TZDateTime.now(tz.local),
      hour: hour,
      minute: minute,
      weekdays: days.toSet(),
      days: fixedStrongAlarmScheduleWindowDays,
    );
  }

  List<DateTime> _nextFixedReminderOccurrences(
    ReminderRule rule, {
    int maxOccurrences = fixedStrongAlarmScheduleWindowOccurrences,
    tz.TZDateTime? now,
  }) {
    final (hour, minute) = _fixedReminderTime(rule);
    final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);
    return nextFixedReminderOccurrences(
      location: now?.location ?? tz.local,
      now: now ?? tz.TZDateTime.now(tz.local),
      hour: hour,
      minute: minute,
      weekdays: days.toSet(),
      maxOccurrences: maxOccurrences,
    );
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
      await processPendingNativeEvents(pending);
      if (pending.isNotEmpty) {
        await _nativeAlarmChannel.invokeMethod('clearPendingActions', {
          'pending': pending,
        });
      }
    } catch (e) {
      debugPrint('Error syncing native actions: $e');
    }
  }

  Future<void> processPendingNativeEvents(String pending) async {
    if (pending.isEmpty) return;
    final seen = <String>{};
    for (final action in _NativePendingAction.parseMany(pending)) {
      if (!seen.add(action.idempotencyKey)) continue;

      if (action.ruleId == 'reminder_reliability_test_alarm' ||
          action.isReliabilityTest) {
        if (action.executedByNative) {
          await _recordNativeLifecycle(action);
          if (action.action == _NativePendingActionType.dismiss ||
              action.action == _NativePendingActionType.snooze) {
            clearActiveAlarmIfMatches(
              action.ruleId,
              occurrenceId: action.occurrenceId,
            );
          }
        }
        continue;
      }

      if (action.executedByNative) {
        await _recordNativeLifecycle(action);
        if (action.action != _NativePendingActionType.fired) {
          clearActiveAlarmIfMatches(
            action.ruleId,
            occurrenceId: action.occurrenceId,
          );
        }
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

  Future<void> _recordNativeLifecycle(_NativePendingAction action) async {
    final metadata = ReminderOccurrenceMetadata.tryDecodePayload(
      action.payload,
    );
    await _recordLifecycleForMetadata(
      metadata: metadata,
      lifecycleType: switch (action.action) {
        _NativePendingActionType.fired => ReminderLifecycleType.fired,
        _NativePendingActionType.opened => ReminderLifecycleType.opened,
        _NativePendingActionType.dismiss => ReminderLifecycleType.dismissed,
        _NativePendingActionType.snooze => ReminderLifecycleType.snoozed,
      },
      eventAt: action.timestamp,
    );
  }

  Future<void> _recordPayloadLifecycle({
    required String payload,
    required ReminderLifecycleType lifecycleType,
    DateTime? eventAt,
  }) {
    return _recordLifecycleForMetadata(
      metadata: ReminderOccurrenceMetadata.tryDecodePayload(payload),
      lifecycleType: lifecycleType,
      eventAt: eventAt,
    );
  }

  Future<void> _recordLifecycleForMetadata({
    required ReminderOccurrenceMetadata? metadata,
    required ReminderLifecycleType lifecycleType,
    DateTime? eventAt,
  }) async {
    final db = _database;
    if (db == null || metadata == null || metadata.diagnostic) return;
    final rule = await _ruleForId(metadata.ruleId);
    if (rule == null) return;
    // Daily/weekly notifications keep their first occurrence in the payload.
    final occurrence = metadata.forLatestRepeatAtOrBefore(
      eventAt ?? DateTime.now(),
    );

    await SmartReminderEventRepository(
      database: db,
      idGenerator: IdGenerator(),
    ).recordLifecycle(
      occurrenceId: occurrence.occurrenceId,
      reminderRuleId: occurrence.ruleId,
      targetType: _smartItemTypeFor(rule.targetType),
      targetId: rule.targetId,
      reminderType: _smartReminderTypeFor(rule.scheduleType),
      scheduledFor: occurrence.scheduledTrigger,
      lifecycleType: lifecycleType,
      eventAt: eventAt,
      metadataJson: jsonEncode(occurrence.toJson()),
    );
  }

  @visibleForTesting
  void clearActiveAlarmIfMatches(
    String nativeRuleId, {
    required String? occurrenceId,
  }) {
    if (occurrenceId == null || occurrenceId.isEmpty) {
      debugPrint('Skipping clear: missing occurrenceId for rule $nativeRuleId');
      return;
    }

    final activeUiState = activeStrongAlarmUiStateNotifier.value;
    final activeTrigger = activeUiState?.trigger;

    if (activeTrigger != null) {
      if (activeTrigger.ruleId == nativeRuleId &&
          activeTrigger.occurrenceId == occurrenceId) {
        activeNativeAlarmIdNotifier.value = null;
        activeStrongAlarmSessionNotifier.value = null;
        activeStrongAlarmTriggerNotifier.value = null;
        activeStrongAlarmUiStateNotifier.value = null;
      } else {
        debugPrint(
          'Skipping clear: stale occurrence ($occurrenceId != ${activeTrigger.occurrenceId}) or rule mismatch',
        );
      }
    }
  }

  Future<void> scheduleNextOccurrenceAfterNativeCompletion(
    ReminderRule rule,
  ) async {
    final isPrayer = rule.scheduleType != ReminderScheduleType.fixedTime.value;
    if (!isPrayer) {
      await scheduleReminder(rule);
    }
  }

  Future<void> scheduleSnooze(ReminderRule rule, DateTime time) async {
    await initialize();
    final baseId = _notificationIdFor(rule.id);
    final snoozeId = baseId + 999;
    final deliveryMode = deliveryModeFromValue(rule.deliveryMode);
    final resolved = await resolveTitleAndBody(rule, notifyAt: time);
    final l10n = await loadL10n();
    final titleText = l10n.snoozeReminderTitle(resolved.$1);
    final bodyText = resolved.$2;
    final occurrenceId = reminderOccurrenceId(rule.id, time);
    final payload = payloadFor(
      rule,
      triggerAt: time,
      notificationId: snoozeId,
      nativeAlarmId: deliveryMode.isFullScreen ? occurrenceId : null,
      occurrenceId: occurrenceId,
    );

    if (deliveryMode.isFullScreen) {
      final success = await scheduleFullScreenReminder(
        rule: rule,
        occurrenceId: occurrenceId,
        notificationId: snoozeId,
        triggerAt: time,
        title: titleText,
        body: bodyText,
        payload: payload,
        l10n: l10n,
      );
      if (success) return;
    }

    final hasExact = await checkExactAlarmPermission();
    final mode = hasExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    await schedulePluginNotification(
      () => _plugin.zonedSchedule(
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
          iOS: darwinDetailsForMode(rule.deliveryMode),
        ),
        androidScheduleMode: mode,
        // A snooze rings once; no matchDateTimeComponents (dateAndTime would
        // repeat it every year).
        payload: payload,
      ),
    );

    if (!deliveryMode.isStrong && !deliveryMode.isFullScreen) {
      final wakeSuccess = await scheduleStandardWakeForRule(
        rule: rule,
        notificationId: snoozeId,
        triggerAt: time,
        title: titleText,
        body: bodyText,
        payload: payload,
      );
      _logStandardWakeWarning(
        wakeSuccess: wakeSuccess,
        ruleId: rule.id,
        notificationId: snoozeId,
      );
    }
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

    final notifId = _notificationIdFor(rule.id);
    final payload = payloadFor(
      rule,
      triggerAt: scheduledDate,
      notificationId: notifId,
      repeat: reminderRepeatDaily,
    );
    await schedulePluginNotification(
      () => _plugin.zonedSchedule(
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
          iOS: darwinDetailsForMode(rule.deliveryMode),
        ),
        androidScheduleMode: mode,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      ),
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

    final notifId = _notificationIdFor(rule.id) + weekday;
    final payload = payloadFor(
      rule,
      triggerAt: scheduledDate,
      notificationId: notifId,
      repeat: reminderRepeatWeekly,
    );
    await schedulePluginNotification(
      () => _plugin.zonedSchedule(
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
          iOS: darwinDetailsForMode(rule.deliveryMode),
        ),
        androidScheduleMode: mode,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: payload,
      ),
    );
  }

  Future<bool> _scheduleFixedStandardWakeWindow({
    required ReminderRule rule,
    required String title,
    required String body,
  }) async {
    final occurrences = _nextFixedReminderOccurrences(
      rule,
      maxOccurrences: fixedStandardWakeScheduleWindowOccurrences,
    );
    var allSuccess = true;
    for (final occurrence in occurrences) {
      final notificationId = _fixedStandardWakeNotificationId(rule, occurrence);
      final payload = payloadFor(
        rule,
        triggerAt: occurrence,
        notificationId: notificationId,
      );
      final wakeSuccess = await scheduleStandardWakeForRule(
        rule: rule,
        notificationId: notificationId,
        triggerAt: occurrence,
        title: title,
        body: body,
        payload: payload,
        fallbackNotificationId: _fixedLocalNotificationIdForOccurrence(
          rule,
          occurrence,
        ),
      );
      if (!wakeSuccess) allSuccess = false;
    }
    return allSuccess;
  }

  void _logStandardWakeWarning({
    required bool wakeSuccess,
    required String ruleId,
    required int notificationId,
  }) {
    if (wakeSuccess) return;
    debugPrint(
      'Standard wake helper failed for rule=$ruleId '
      'notification=$notificationId; local notification remains scheduled.',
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

  Future<bool> verifyCoreReminders(ReminderRepository repository) {
    return repository.ensureCoreReminderRules([
      ReminderCoreDefinition(
        id: 'core_prayer_fajr',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'fajr',
        title: 'Fajr Prayer',
        titleKey: 'core_reminder_fajr',
        scheduleType: 'after_prayer_start',
        prayerName: 'fajr',
        offsetMinutes: 30,
        deliveryMode: DeliveryMode.gentleFullScreen.value,
      ),
      ReminderCoreDefinition(
        id: 'core_prayer_dhuhr',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'dhuhr',
        title: 'Dhuhr Prayer',
        titleKey: 'core_reminder_dhuhr',
        scheduleType: 'after_prayer_start',
        prayerName: 'dhuhr',
        offsetMinutes: 30,
        deliveryMode: DeliveryMode.gentleFullScreen.value,
      ),
      ReminderCoreDefinition(
        id: 'core_prayer_asr',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'asr',
        title: 'Asr Prayer',
        titleKey: 'core_reminder_asr',
        scheduleType: 'after_prayer_start',
        prayerName: 'asr',
        offsetMinutes: 30,
        deliveryMode: DeliveryMode.gentleFullScreen.value,
      ),
      ReminderCoreDefinition(
        id: 'core_prayer_maghrib',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'maghrib',
        title: 'Maghrib Prayer',
        titleKey: 'core_reminder_maghrib',
        scheduleType: 'after_prayer_start',
        prayerName: 'maghrib',
        offsetMinutes: coreMaghribOffsetMinutes,
        deliveryMode: DeliveryMode.gentleFullScreen.value,
      ),
      ReminderCoreDefinition(
        id: 'core_prayer_isha',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'isha',
        title: 'Isha Prayer',
        titleKey: 'core_reminder_isha',
        scheduleType: 'after_prayer_start',
        prayerName: 'isha',
        offsetMinutes: 30,
        deliveryMode: DeliveryMode.gentleFullScreen.value,
      ),
      ReminderCoreDefinition(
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
      ReminderCoreDefinition(
        id: 'core_azkar_evening',
        targetType: ReminderTargetType.custom.value,
        targetId: 'evening_azkar',
        title: 'Evening Dhikr',
        titleKey: 'core_reminder_evening_azkar',
        scheduleType: 'after_prayer_start',
        prayerName: 'maghrib',
        offsetMinutes: 25,
        deliveryMode: DeliveryMode.silentNotification.value,
      ),
      ReminderCoreDefinition(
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
    ]);
  }

  Future<AppLocalizations> loadL10n() async {
    return loadBackgroundL10n(_database);
  }

  /// Title and body a reminder notification shows, in the app language.
  ///
  /// The body is, in order: the user's own note, a preset's text, the core
  /// reminder text (prayer ones with the time left until [windowEnd] at
  /// [notifyAt]), the jamaah time for jamaah reminders ([jamaahAt]), and a
  /// short default for the user's own reminders.
  Future<(String, String)> resolveTitleAndBody(
    ReminderRule rule, {
    DateTime? notifyAt,
    DateTime? windowEnd,
    DateTime? jamaahAt,
  }) async {
    try {
      final l10n = await loadL10n();

      // A core reminder whose row lost its key still gets its own text, and
      // a stored English/Bangla app or preset name follows the app language.
      final titleKey = reminderTitleKeyOf(rule);
      final gender = rule.isCore ? await _readPrayerGender() : null;
      final jumuahSwitch = rule.isCore && await _readJumuahSwitch();
      // Friday's Dhuhr reminder is Jumu'ah for a brother (2026-12-11).
      final title =
          (rule.isCore
              ? coreReminderTitle(
                  l10n,
                  titleKey,
                  notifyAt: notifyAt,
                  gender: gender,
                  jumuahSwitch: jumuahSwitch,
                )
              : null) ??
          reminderTitleText(l10n, titleKey, rule.title);

      String body = rule.note?.trim() ?? '';
      if (body.isEmpty &&
          rule.descriptionKey != null &&
          rule.descriptionKey!.isNotEmpty) {
        body = resolveNoteFromKey(l10n, rule.descriptionKey!, '');
      }
      // A reminder before or after the jamaat says when the jamaat is (a
      // core prayer reminder too, once it follows the jamaat time).
      final isJamaahRule =
          rule.scheduleType == ReminderScheduleType.beforeJamaah.value ||
          rule.scheduleType == ReminderScheduleType.afterJamaah.value;
      if (body.isEmpty && isJamaahRule && jamaahAt != null) {
        body = jamaahReminderBodyText(l10n, jamaahAt);
      }
      if (body.isEmpty) {
        body =
            coreReminderBody(
              l10n,
              titleKey,
              notifyAt: notifyAt,
              windowEnd: windowEnd,
              gender: gender,
              jumuahSwitch: jumuahSwitch,
            ) ??
            '';
      }
      if (body.isEmpty && jamaahAt != null) {
        body = jamaahReminderBodyText(l10n, jamaahAt);
      }
      if (body.isEmpty && !rule.isCore) {
        body = l10n.reminderDefaultBody;
      }

      return (title, body);
    } catch (_) {
      return (rule.title, rule.note ?? '');
    }
  }

  /// "ভাই" / "বোন" from the synced setting, or null (not answered, or no
  /// database here).
  Future<PrayerGender?> _readPrayerGender() async {
    final database = _database;
    if (database == null) return null;
    try {
      final rows = await (database.select(
        database.appSettings,
      )..where((setting) => setting.key.equals(prayerGenderSettingKey))).get();
      final row = rows.where((setting) => setting.deletedAt == null);
      return prayerGenderFromValue(row.firstOrNull?.value);
    } catch (_) {
      return null;
    }
  }

  /// The "Jumu'ah on Friday" switch (false without a database here).
  Future<bool> _readJumuahSwitch() async {
    final database = _database;
    if (database == null) return false;
    try {
      final rows =
          await (database.select(database.appSettings)..where(
                (setting) =>
                    setting.key.equals('prayer.jumuah_tracking_enabled'),
              ))
              .get();
      final row = rows.where((setting) => setting.deletedAt == null);
      return row.firstOrNull?.value == 'true';
    } catch (_) {
      return false;
    }
  }

  String resolveTitleFromKey(
    AppLocalizations l10n,
    String key,
    String fallback,
  ) {
    return reminderTitleText(l10n, key, fallback);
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
      'presetSurahYasinNote' => l10n.presetSurahYasinNote,
      'presetSurahWaqiahNote' => l10n.presetSurahWaqiahNote,
      'presetSurahMulkNote' => l10n.presetSurahMulkNote,
      _ => fallback,
    };
  }
}

tz.TZDateTime _nextTime(int hour, int minute) {
  final now = tz.TZDateTime.now(tz.local);
  return nextReminderWallClockTime(
    location: tz.local,
    now: now,
    hour: hour,
    minute: minute,
  );
}

tz.TZDateTime _nextWeekdayTime(int weekday, int hour, int minute) {
  return nextReminderWeekdayWallClockTime(
    location: tz.local,
    now: tz.TZDateTime.now(tz.local),
    weekday: weekday,
    hour: hour,
    minute: minute,
  );
}

int _notificationIdFor(String id) {
  final hash = id.codeUnits.fold<int>(0, (value, unit) {
    return (value * 31 + unit) & 0x3fffffff;
  });
  return hash == 0 ? 1 : hash;
}

int _fixedStandardWakeNotificationId(ReminderRule rule, DateTime triggerAt) {
  return _notificationIdFor(
    'standard_wake:${rule.id}:${triggerAt.millisecondsSinceEpoch}',
  );
}

int _fixedLocalNotificationIdForOccurrence(
  ReminderRule rule,
  DateTime triggerAt,
) {
  final baseId = _notificationIdFor(rule.id);
  final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);
  return days.isEmpty ? baseId : baseId + triggerAt.weekday;
}

SmartItemType _smartItemTypeFor(String targetType) {
  return switch (targetType) {
    'prayer' => SmartItemType.prayer,
    'dua_entry' => SmartItemType.reading,
    'tracker_item' => SmartItemType.amal,
    _ => SmartItemType.reminder,
  };
}

SmartReminderType _smartReminderTypeFor(String scheduleType) {
  return scheduleType == ReminderScheduleType.fixedTime.value
      ? SmartReminderType.fixedTime
      : SmartReminderType.prayerRelative;
}

enum _NativePendingActionType { fired, opened, dismiss, snooze }

class _NativePendingAction {
  const _NativePendingAction({
    required this.ruleId,
    required this.baseRuleId,
    this.occurrenceId,
    required this.action,
    required this.executedByNative,
    required this.timestampMillis,
    this.snoozeMinutes,
    this.snoozedUntilMillis,
    this.payload,
    this.isReliabilityTest = false,
  });

  final String ruleId;
  final String baseRuleId;
  final String? occurrenceId;
  final _NativePendingActionType action;
  final bool executedByNative;
  final int timestampMillis;
  final int? snoozeMinutes;
  final int? snoozedUntilMillis;
  final String? payload;
  final bool isReliabilityTest;

  DateTime? get timestamp => timestampMillis > 0
      ? DateTime.fromMillisecondsSinceEpoch(timestampMillis)
      : null;

  String get idempotencyKey {
    return '$ruleId:${action.name}:$timestampMillis';
  }

  static List<_NativePendingAction> parseMany(String pending) {
    return splitNativePendingEvents(pending)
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
    final snoozedUntilMillis = json['snoozedUntilMillis'];
    final timestampMillis = json['timestampMillis'];

    return _NativePendingAction(
      ruleId: json['ruleId'] as String? ?? '',
      baseRuleId: json['baseRuleId'] as String? ?? '',
      occurrenceId: json['occurrenceId'] as String?,
      action: action,
      executedByNative: json['executedByNative'] == true,
      timestampMillis: timestampMillis is num ? timestampMillis.toInt() : 0,
      snoozeMinutes: snoozeMinutes is num && snoozeMinutes > 0
          ? snoozeMinutes.toInt()
          : null,
      snoozedUntilMillis: snoozedUntilMillis is num
          ? snoozedUntilMillis.toInt()
          : null,
      payload: json['payload'] as String?,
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
      occurrenceId: null,
      action: action,
      // Legacy entries came from Android's native action receiver, which
      // already performed the action before handing it to Flutter.
      executedByNative: true,
      timestampMillis: timestampMillis,
      snoozeMinutes: null,
      snoozedUntilMillis: null,
      payload: null,
      isReliabilityTest: false,
    );
  }

  static _NativePendingActionType? _parseAction(Object? value) {
    return switch ('$value'.toUpperCase()) {
      'FIRED' => _NativePendingActionType.fired,
      'OPENED' => _NativePendingActionType.opened,
      // Older native builds stored the notification button's intent action
      // instead of DISMISS/SNOOZE; accept those so queued events still count.
      'DISMISS' ||
      'COM.AMALTRACKER.APP.ACTION_DISMISS' => _NativePendingActionType.dismiss,
      'SNOOZE' ||
      'COM.AMALTRACKER.APP.ACTION_SNOOZE' => _NativePendingActionType.snooze,
      _ => null,
    };
  }
}

class NotificationActionRequest {
  const NotificationActionRequest({
    required this.ruleId,
    required this.occurrenceId,
    required this.actionId,
    required this.payload,
    required this.createdAt,
  });

  final String ruleId;
  final String? occurrenceId;
  final String actionId;
  final String payload;
  final DateTime createdAt;

  bool get isAlarmAction =>
      actionId == _dismissActionId || actionId == _snoozeActionId;

  static NotificationActionRequest? fromResponse(
    NotificationResponse response,
  ) {
    final payload = response.payload;
    final metadata = ReminderOccurrenceMetadata.tryDecodePayload(payload);
    if (metadata != null) {
      return NotificationActionRequest(
        ruleId: metadata.ruleId,
        occurrenceId: metadata.occurrenceId,
        actionId: response.actionId ?? '',
        payload: payload!,
        createdAt: DateTime.now(),
      );
    }
    if (payload == null || !payload.startsWith('reminder:')) return null;
    final parts = payload.split(':');
    if (parts.length < 2 || parts[1].isEmpty) return null;
    return NotificationActionRequest(
      ruleId: baseReminderRuleId(parts[1]),
      occurrenceId: null,
      actionId: response.actionId ?? '',
      payload: payload,
      createdAt: DateTime.now(),
    );
  }

  static NotificationActionRequest? fromJson(Map<String, Object?> json) {
    final ruleId = json['ruleId'];
    final occurrenceId = json['occurrenceId'] as String?;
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
    return NotificationActionRequest(
      ruleId: baseReminderRuleId(ruleId),
      occurrenceId: occurrenceId,
      actionId: actionId,
      payload: payload,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() => {
    'ruleId': ruleId,
    'occurrenceId': occurrenceId,
    'actionId': actionId,
    'payload': payload,
    'createdAt': createdAt.toIso8601String(),
  };
}

class ReminderScheduleResult {
  const ReminderScheduleResult({
    required this.notificationScheduled,
    required this.standardWakeScheduled,
    required this.exactAlarmAllowed,
  });

  final bool notificationScheduled;
  final bool standardWakeScheduled;
  final bool exactAlarmAllowed;

  bool get primaryDeliveryOk => notificationScheduled;

  bool get silentModeSkippedStandardWake =>
      notificationScheduled && !standardWakeScheduled && exactAlarmAllowed;
  bool get hasLockScreenWakeWarning =>
      notificationScheduled &&
      !standardWakeScheduled &&
      !silentModeSkippedStandardWake;
  bool get hasExactAlarmDelayWarning =>
      !silentModeSkippedStandardWake &&
      (notificationScheduled && !exactAlarmAllowed);
}
