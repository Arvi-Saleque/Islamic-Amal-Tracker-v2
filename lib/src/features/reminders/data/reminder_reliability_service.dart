import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'reminder_notification_service.dart';
import 'reminder_repository.dart';
import '../presentation/providers/reminders_providers.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';

final reminderReliabilityServiceProvider = Provider<ReminderReliabilityService>(
  (ref) {
    return ReminderReliabilityService(
      notificationService: ref.watch(reminderNotificationServiceProvider),
      reminderRepository: ref.watch(reminderRepositoryProvider),
      reconciliationService: ref.watch(reminderReconciliationProvider),
      sharedPreferences: ref.watch(sharedPreferencesProvider),
    );
  },
);

final reminderReliabilityStatusProvider =
    AsyncNotifierProvider<
      ReminderReliabilityStatusController,
      ReminderReliabilityStatus
    >(ReminderReliabilityStatusController.new);

class ReminderReliabilityStatusController
    extends AsyncNotifier<ReminderReliabilityStatus>
    with WidgetsBindingObserver {
  @override
  Future<ReminderReliabilityStatus> build() async {
    WidgetsBinding.instance.addObserver(this);
    final rulesSubscription = ref
        .watch(reminderRepositoryProvider)
        .watchEnabledRules()
        .skip(1)
        .listen((_) => unawaited(refresh()));
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      rulesSubscription.cancel();
    });
    return ref.read(reminderReliabilityServiceProvider).getStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refresh());
    }
  }

  /// Reads the status again. The old value stays shown meanwhile, so rows
  /// and the Settings chip don't flicker every time the app comes back.
  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(reminderReliabilityServiceProvider).getStatus(),
    );
  }

  Future<void> openAction(ReminderReliabilityAction action) async {
    await ref.read(reminderReliabilityServiceProvider).openAction(action);
  }

  Future<bool> scheduleTestAlarm({
    required String title,
    required String body,
    required String dismissLabel,
    required String snoozeLabel,
  }) async {
    final result = await ref
        .read(reminderReliabilityServiceProvider)
        .scheduleTestAlarm(
          title: title,
          body: body,
          dismissLabel: dismissLabel,
          snoozeLabel: snoozeLabel,
        );
    unawaited(refresh());
    return result;
  }

  Future<bool> cancelTestAlarm() async {
    final result = await ref
        .read(reminderReliabilityServiceProvider)
        .cancelTestAlarm();
    unawaited(refresh());
    return result;
  }

  Future<ReminderScheduleResult> showSilentTest({
    required String title,
    required String body,
  }) async {
    final result = await ref
        .read(reminderReliabilityServiceProvider)
        .showSilentTest(title: title, body: body);
    unawaited(refresh());
    return result;
  }

  Future<ReminderScheduleResult> showGentleTest({
    required String title,
    required String body,
  }) async {
    final result = await ref
        .read(reminderReliabilityServiceProvider)
        .showGentleTest(title: title, body: body);
    unawaited(refresh());
    return result;
  }

  Future<bool> dismissReliabilityTestAlarm() {
    return ref
        .read(reminderReliabilityServiceProvider)
        .dismissReliabilityTestAlarm();
  }

  Future<void> pollTimingDiagnostic() async {
    final currentStatus = state.whenOrNull(data: (d) => d);
    if (currentStatus == null) return;
    final newDiagnostic = await ref
        .read(reminderReliabilityServiceProvider)
        .getTimingDiagnostic();
    if (newDiagnostic != null &&
        newDiagnostic.actualTriggerAt !=
            currentStatus.timingDiagnostic?.actualTriggerAt) {
      state = AsyncValue.data(
        ReminderReliabilityStatus(
          notificationsAllowed: currentStatus.notificationsAllowed,
          exactAlarmAllowed: currentStatus.exactAlarmAllowed,
          fullScreenIntentLikelyAllowed:
              currentStatus.fullScreenIntentLikelyAllowed,
          batteryOptimizationIgnored: currentStatus.batteryOptimizationIgnored,
          strongAlarmChannelEnabled: currentStatus.strongAlarmChannelEnabled,
          gentleChannel: currentStatus.gentleChannel,
          prayerChannel: currentStatus.prayerChannel,
          azkarChannel: currentStatus.azkarChannel,
          jamaahChannel: currentStatus.jamaahChannel,
          strongAlarmFallbackChannel: currentStatus.strongAlarmFallbackChannel,
          silentChannel: currentStatus.silentChannel,
          silentChannelEnabled: currentStatus.silentChannelEnabled,
          doNotDisturbMayBlock: currentStatus.doNotDisturbMayBlock,
          nativeAlarmBridgeAvailable: currentStatus.nativeAlarmBridgeAvailable,
          manufacturer: currentStatus.manufacturer,
          canOpenManufacturerSettings:
              currentStatus.canOpenManufacturerSettings,
          hasEnabledAzkarReminders: currentStatus.hasEnabledAzkarReminders,
          hasEnabledJamaahReminders: currentStatus.hasEnabledJamaahReminders,
          duplicateActiveReminderCount:
              currentStatus.duplicateActiveReminderCount,
          pendingNativeAlarmCount: currentStatus.pendingNativeAlarmCount,
          lastTestResult: currentStatus.lastTestResult,
          timingDiagnostic: newDiagnostic,
        ),
      );
    }
  }
}

class ReminderReliabilityService {
  ReminderReliabilityService({
    required ReminderNotificationService notificationService,
    required ReminderRepository reminderRepository,
    required ReminderReconciliationService reconciliationService,
    required SharedPreferences sharedPreferences,
  }) : _notificationService = notificationService,
       _reminderRepository = reminderRepository,
       _reconciliationService = reconciliationService,
       _sharedPreferences = sharedPreferences;

  static const MethodChannel _nativeAlarmChannel = MethodChannel(
    'iam/native_alarm',
  );

  static const String testAlarmRuleId = 'reminder_reliability_test_alarm';
  static const String testAlarmOccurrenceId =
      'reminder_reliability_test_alarm_once';
  static const String _lastTestResultKey = 'reminder_reliability_last_test';

  final ReminderNotificationService _notificationService;
  final ReminderRepository _reminderRepository;
  final ReminderReconciliationService _reconciliationService;
  final SharedPreferences _sharedPreferences;

  Future<ReminderReliabilityStatus> getStatus() async {
    await _notificationService.initialize();
    final optionalFeatureUsage = await _loadOptionalFeatureUsage();

    int duplicateCount = 0;
    try {
      final groups = await _reminderRepository.getActiveDuplicateRuleGroups();
      duplicateCount = groups.length;
    } catch (_) {}

    int? pendingAlarms;
    try {
      final rawDiagnostics = await _nativeAlarmChannel
          .invokeMethod<List<dynamic>>('getNativeAlarmDiagnostics');
      if (rawDiagnostics != null) {
        pendingAlarms = rawDiagnostics
            .where((item) => item is Map && item['pendingIntentExists'] == true)
            .length;
      }
    } catch (_) {}

    ReminderTestResult lastTestResult = ReminderTestResult.notTested;
    final savedResult = _sharedPreferences.getString(_lastTestResultKey);
    if (savedResult == 'passed') {
      lastTestResult = ReminderTestResult.passed;
    } else if (savedResult == 'failed') {
      lastTestResult = ReminderTestResult.failed;
    }

    final timingDiagnostic = await getTimingDiagnostic();
    try {
      final raw = await _nativeAlarmChannel.invokeMethod<Map<dynamic, dynamic>>(
        'getReminderReliabilityStatus',
      );
      if (raw != null) {
        return ReminderReliabilityStatus.fromNativeMap(
          raw,
          optionalFeatureUsage: optionalFeatureUsage,
          duplicateActiveReminderCount: duplicateCount,
          pendingNativeAlarmCount: pendingAlarms,
          lastTestResult: lastTestResult,
          timingDiagnostic: timingDiagnostic,
        );
      }
    } catch (_) {
      // Fall back to Flutter-visible checks below.
    }

    final notificationsAllowed = await _notificationService
        .areNotificationsAllowed();
    final exactAlarmAllowed = await _notificationService
        .canScheduleExactAlarms();
    final fullScreenIntentLikelyAllowed = await _notificationService
        .canUseFullScreenIntent();
    final batteryOptimizationIgnored = await _notificationService
        .isIgnoringBatteryOptimizations();
    final strongAlarmChannelEnabled = await _notificationService
        .isAlarmChannelHighImportance();
    final manufacturer = await _notificationService.getDeviceManufacturer();
    final canOpenManufacturerSettings = await _notificationService
        .canOpenManufacturerAutoStartSettings();

    return ReminderReliabilityStatus(
      notificationsAllowed: notificationsAllowed,
      exactAlarmAllowed: exactAlarmAllowed,
      fullScreenIntentLikelyAllowed: fullScreenIntentLikelyAllowed,
      batteryOptimizationIgnored: batteryOptimizationIgnored,
      strongAlarmChannelEnabled: strongAlarmChannelEnabled,
      gentleChannel: ReminderChannelHealth.healthy,
      prayerChannel: ReminderChannelHealth.healthy,
      azkarChannel: ReminderChannelHealth.healthy,
      jamaahChannel: ReminderChannelHealth.healthy,
      strongAlarmFallbackChannel: ReminderChannelHealth.healthy,
      silentChannelEnabled: true,
      doNotDisturbMayBlock: null,
      nativeAlarmBridgeAvailable: false,
      manufacturer: manufacturer,
      canOpenManufacturerSettings: canOpenManufacturerSettings,
      hasEnabledAzkarReminders: optionalFeatureUsage.hasEnabledAzkarReminders,
      hasEnabledJamaahReminders: optionalFeatureUsage.hasEnabledJamaahReminders,
      duplicateActiveReminderCount: duplicateCount,
      pendingNativeAlarmCount: pendingAlarms,
      lastTestResult: lastTestResult,
      timingDiagnostic: timingDiagnostic,
    );
  }

  Future<ReminderTestTimingDiagnostic?> getTimingDiagnostic() async {
    final savedTestType = _sharedPreferences.getString('test_diagnostic_type');
    final savedRequestedAt = _sharedPreferences.getInt(
      'test_diagnostic_requested_at',
    );
    final savedExpectedAt = _sharedPreferences.getInt(
      'test_diagnostic_expected_at',
    );

    if (savedTestType == null ||
        savedRequestedAt == null ||
        savedExpectedAt == null) {
      return null;
    }

    final testType = ReminderTestType.values.firstWhere(
      (e) => e.name == savedTestType,
      orElse: () => ReminderTestType.gentle,
    );
    final requestedAt = DateTime.fromMillisecondsSinceEpoch(savedRequestedAt);
    final expectedAt = DateTime.fromMillisecondsSinceEpoch(savedExpectedAt);

    final notificationScheduled = _sharedPreferences.getBool(
      'test_diagnostic_flutter_scheduled',
    );
    final standardWakeScheduledFromPrefs = _sharedPreferences.getBool(
      'test_diagnostic_native_scheduled',
    );

    DateTime? actualAt;

    String? scheduleError;
    bool? standardWakeScheduled = standardWakeScheduledFromPrefs;

    try {
      final rawStandard = await _nativeAlarmChannel
          .invokeMethod<Map<dynamic, dynamic>>('getStandardWakeDiagnostics');
      if (rawStandard != null) {
        scheduleError = rawStandard['lastStandardWakeScheduleError'] as String?;
        final firedRuleId =
            rawStandard['lastStandardWakeFiredRuleId'] as String?;
        final firedAtMillis = rawStandard['lastStandardWakeFiredAt'] as int?;
        if (firedAtMillis != null && firedRuleId != null) {
          final firedAt = DateTime.fromMillisecondsSinceEpoch(firedAtMillis);
          if ((testType == ReminderTestType.gentle &&
                  firedRuleId == 'gentle_test') ||
              (testType == ReminderTestType.silent &&
                  firedRuleId == 'silent_test')) {
            if (firedAt.isAfter(requestedAt)) {
              actualAt = firedAt;
            }
          }
        }
      }
    } catch (_) {}

    if (testType == ReminderTestType.strong && actualAt == null) {
      if (ReminderNotificationService
              .activeStrongAlarmSessionNotifier
              .value
              ?.ruleId ==
          testAlarmRuleId) {
        actualAt = DateTime.now();
      } else {
        try {
          final rawStandard = await _nativeAlarmChannel
              .invokeMethod<Map<dynamic, dynamic>>(
                'getStandardWakeDiagnostics',
              );
          if (rawStandard != null) {
            final firedRuleId =
                rawStandard['lastStrongAlarmFiredRuleId'] as String?;
            final firedAtMillis = rawStandard['lastStrongAlarmFiredAt'] as int?;
            if (firedRuleId == testAlarmRuleId && firedAtMillis != null) {
              final firedAt = DateTime.fromMillisecondsSinceEpoch(
                firedAtMillis,
              );
              if (firedAt.isAfter(requestedAt)) {
                actualAt = firedAt;
              }
            }
          }

          if (actualAt == null) {
            final rawDiagnostics = await _nativeAlarmChannel
                .invokeMethod<List<dynamic>>('getNativeAlarmDiagnostics');
            if (rawDiagnostics != null) {
              final testAlarm = rawDiagnostics.firstWhere(
                (item) => item is Map && item['ruleId'] == testAlarmRuleId,
                orElse: () => null,
              );
              if (testAlarm == null) {
                // The alarm is gone from scheduled diagnostics, meaning it likely fired.
                // But we don't have the exact time if it wasn't recorded, or if it was cleared.
              }
            }
          }
        } catch (_) {}
      }
    }

    return ReminderTestTimingDiagnostic(
      testType: testType,
      requestedAt: requestedAt,
      expectedTriggerAt: expectedAt,
      actualTriggerAt: actualAt,
      failureReason: scheduleError,
      notificationScheduled: notificationScheduled,
      standardWakeScheduled: standardWakeScheduled,
    );
  }

  Future<ReminderOptionalFeatureUsage> _loadOptionalFeatureUsage() async {
    try {
      final rules = await _reminderRepository.watchEnabledRules().first;
      bool usesChannel(String channelId) {
        return rules.any(
          (rule) =>
              ReminderNotificationService.getChannelId(
                deliveryMode: rule.deliveryMode,
                targetType: rule.targetType,
                targetId: rule.targetId,
                scheduleType: rule.scheduleType,
                categoryId: rule.categoryId,
              ) ==
              channelId,
        );
      }

      return ReminderOptionalFeatureUsage(
        hasEnabledAzkarReminders: usesChannel(
          ReminderNotificationService.channelAzkarV6,
        ),
        hasEnabledJamaahReminders: usesChannel(
          ReminderNotificationService.channelJamaahV6,
        ),
      );
    } catch (_) {
      return const ReminderOptionalFeatureUsage();
    }
  }

  Future<void> openAction(ReminderReliabilityAction action) async {
    switch (action) {
      case ReminderReliabilityAction.requestNotifications:
        await _notificationService.requestNotificationPermission();
      case ReminderReliabilityAction.openAppNotificationSettings:
        await _notificationService.openAppNotificationSettings();
      case ReminderReliabilityAction.openExactAlarmSettings:
        await _notificationService.openExactAlarmSettings();
      case ReminderReliabilityAction.openBatteryOptimizationSettings:
        await _notificationService.openBatteryOptimizationSettings();
      case ReminderReliabilityAction.requestIgnoreBatteryOptimizations:
        await _notificationService.requestIgnoreBatteryOptimizations();
      case ReminderReliabilityAction.openFullScreenIntentSettings:
        await _notificationService.openFullScreenIntentSettings();
      case ReminderReliabilityAction.openStrongAlarmChannelSettings:
        await _notificationService.openStrongAlarmChannelSettings();
      case ReminderReliabilityAction.openStrongAlarmFallbackChannelSettings:
        await _notificationService.openNotificationChannelSettings(
          ReminderNotificationService.channelStrongAlarmFallback,
        );
      case ReminderReliabilityAction.openGentleChannelSettings:
        await _notificationService.openNotificationChannelSettings(
          ReminderNotificationService.channelGentleV6,
        );
      case ReminderReliabilityAction.openPrayerChannelSettings:
        await _notificationService.openNotificationChannelSettings(
          ReminderNotificationService.channelPrayerAlertsV6,
        );
      case ReminderReliabilityAction.openAzkarChannelSettings:
        await _notificationService.openNotificationChannelSettings(
          ReminderNotificationService.channelAzkarV6,
        );
      case ReminderReliabilityAction.openJamaahChannelSettings:
        await _notificationService.openNotificationChannelSettings(
          ReminderNotificationService.channelJamaahV6,
        );
      case ReminderReliabilityAction.openSilentChannelSettings:
        await _notificationService.openNotificationChannelSettings(
          ReminderNotificationService.channelSoft,
        );
      case ReminderReliabilityAction.openManufacturerSettings:
        await _notificationService.openManufacturerAutoStartSettings();
      case ReminderReliabilityAction.openManufacturerOtherPermissions:
        await _notificationService.openManufacturerOtherPermissionsSettings();
      case ReminderReliabilityAction.repairDuplicates:
        await _reconciliationService
            .reconcileScheduledRemindersAfterDataChange();
      case ReminderReliabilityAction.none:
        break;
    }
  }

  Future<void> _saveTestDiagnostic(
    ReminderTestType type,
    DateTime expectedAt,
    ReminderScheduleResult? scheduleResult,
  ) async {
    final now = DateTime.now();
    await _sharedPreferences.setString('test_diagnostic_type', type.name);
    await _sharedPreferences.setInt(
      'test_diagnostic_requested_at',
      now.millisecondsSinceEpoch,
    );
    await _sharedPreferences.setInt(
      'test_diagnostic_expected_at',
      expectedAt.millisecondsSinceEpoch,
    );
    if (scheduleResult != null) {
      await _sharedPreferences.setBool(
        'test_diagnostic_flutter_scheduled',
        scheduleResult.notificationScheduled,
      );
      await _sharedPreferences.setBool(
        'test_diagnostic_native_scheduled',
        scheduleResult.standardWakeScheduled,
      );
    } else {
      await _sharedPreferences.remove('test_diagnostic_flutter_scheduled');
      await _sharedPreferences.remove('test_diagnostic_native_scheduled');
    }
  }

  Future<bool> scheduleTestAlarm({
    required String title,
    required String body,
    required String dismissLabel,
    required String snoozeLabel,
  }) async {
    await _notificationService.initialize();
    if (!await _notificationService.requestNotificationPermission()) {
      return false;
    }
    if (!await _notificationService.requestExactAlarmPermission()) {
      return false;
    }
    if (!await _notificationService.requestFullScreenIntentPermission()) {
      return false;
    }
    try {
      final result = await _nativeAlarmChannel
          .invokeMethod<bool>('scheduleReliabilityTestAlarm', {
            'ruleId': testAlarmRuleId,
            'occurrenceId': testAlarmOccurrenceId,
            'title': title,
            'body': body,
            'dismissLabel': dismissLabel,
            'snoozeLabel': snoozeLabel,
          });
      final bool success = result ?? false;
      if (success) {
        await _saveTestDiagnostic(
          ReminderTestType.strong,
          DateTime.now().add(const Duration(seconds: 30)),
          const ReminderScheduleResult(
            notificationScheduled: false,
            standardWakeScheduled: true,
            exactAlarmAllowed: true,
          ),
        );
      }
      await _sharedPreferences.setString(
        _lastTestResultKey,
        success ? 'passed' : 'failed',
      );
      return success;
    } catch (_) {
      await _sharedPreferences.setString(_lastTestResultKey, 'failed');
      return false;
    }
  }

  Future<bool> cancelTestAlarm() async {
    try {
      // Intentionally uses bulk rule cancel if occurrenceId is omitted in native,
      // but we pass it anyway to be precise if native supports occurrence cleanup.
      final result = await _nativeAlarmChannel.invokeMethod<bool>(
        'cancelReliabilityTestAlarm',
        {'occurrenceId': testAlarmOccurrenceId},
      );
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<ReminderScheduleResult> showSilentTest({
    required String title,
    required String body,
  }) async {
    try {
      final result = await _notificationService.showSilentTest(
        title: title,
        body: body,
      );
      if (result.primaryDeliveryOk) {
        await _saveTestDiagnostic(
          ReminderTestType.silent,
          DateTime.now().add(const Duration(seconds: 20)),
          result,
        );
      }
      await _sharedPreferences.setString(
        _lastTestResultKey,
        result.primaryDeliveryOk ? 'passed' : 'failed',
      );
      return result;
    } catch (_) {
      await _sharedPreferences.setString(_lastTestResultKey, 'failed');
      return const ReminderScheduleResult(
        notificationScheduled: false,
        standardWakeScheduled: false,
        exactAlarmAllowed: false,
      );
    }
  }

  Future<ReminderScheduleResult> showGentleTest({
    required String title,
    required String body,
  }) async {
    try {
      final result = await _notificationService.showGentleTest(
        title: title,
        body: body,
      );
      if (result.primaryDeliveryOk) {
        await _saveTestDiagnostic(
          ReminderTestType.gentle,
          DateTime.now().add(const Duration(seconds: 20)),
          result,
        );
      }
      await _sharedPreferences.setString(
        _lastTestResultKey,
        result.primaryDeliveryOk ? 'passed' : 'failed',
      );
      return result;
    } catch (_) {
      await _sharedPreferences.setString(_lastTestResultKey, 'failed');
      return const ReminderScheduleResult(
        notificationScheduled: false,
        standardWakeScheduled: false,
        exactAlarmAllowed: false,
      );
    }
  }

  Future<bool> dismissReliabilityTestAlarm() async {
    try {
      final result = await _nativeAlarmChannel.invokeMethod<bool>(
        'dismissStrongAlarm',
        {'ruleId': testAlarmRuleId, 'occurrenceId': testAlarmOccurrenceId},
      );
      return result ?? false;
    } catch (_) {
      return false;
    }
  }
}

class ReminderChannelHealth {
  const ReminderChannelHealth({
    required this.exists,
    required this.importanceOk,
    required this.hasSound,
    required this.vibrationOk,
  });

  static const healthy = ReminderChannelHealth(
    exists: true,
    importanceOk: true,
    hasSound: true,
    vibrationOk: true,
  );

  static const silentHealthy = ReminderChannelHealth(
    exists: true,
    importanceOk: true,
    hasSound: false,
    vibrationOk: true,
  );

  final bool exists;
  final bool importanceOk;
  final bool hasSound;
  final bool vibrationOk;

  bool get isHealthy => exists && importanceOk && hasSound && vibrationOk;

  bool get isSilentHealthy =>
      exists && importanceOk && !hasSound && vibrationOk;

  factory ReminderChannelHealth.fromNativeMap(
    Map<dynamic, dynamic> map,
    String prefix, {
    bool fallbackHealthy = true,
    bool? fallbackHasSound,
  }) {
    return ReminderChannelHealth(
      exists: _boolValue(
        map['${prefix}ChannelExists'],
        fallback: fallbackHealthy,
      ),
      importanceOk: _boolValue(
        map['${prefix}ChannelImportanceOk'],
        fallback: fallbackHealthy,
      ),
      hasSound: _boolValue(
        map['${prefix}ChannelHasSound'],
        fallback: fallbackHasSound ?? fallbackHealthy,
      ),
      vibrationOk: _boolValue(
        map['${prefix}ChannelVibrationOk'],
        fallback: fallbackHealthy,
      ),
    );
  }
}

class ReminderOptionalFeatureUsage {
  const ReminderOptionalFeatureUsage({
    this.hasEnabledAzkarReminders = false,
    this.hasEnabledJamaahReminders = false,
  });

  final bool hasEnabledAzkarReminders;
  final bool hasEnabledJamaahReminders;
}

class ReminderReliabilityStatus {
  const ReminderReliabilityStatus({
    required this.notificationsAllowed,
    required this.exactAlarmAllowed,
    required this.fullScreenIntentLikelyAllowed,
    required this.batteryOptimizationIgnored,
    required this.strongAlarmChannelEnabled,
    required this.gentleChannel,
    required this.prayerChannel,
    required this.azkarChannel,
    required this.jamaahChannel,
    this.strongAlarmFallbackChannel = ReminderChannelHealth.healthy,
    this.silentChannel = ReminderChannelHealth.silentHealthy,
    bool? silentChannelEnabled,
    required this.doNotDisturbMayBlock,
    required this.nativeAlarmBridgeAvailable,
    this.manufacturer,
    this.canOpenManufacturerSettings = false,
    this.hasEnabledAzkarReminders = false,
    this.hasEnabledJamaahReminders = false,
    this.duplicateActiveReminderCount = 0,
    this.pendingNativeAlarmCount,
    this.lastTestResult = ReminderTestResult.notTested,
    this.timingDiagnostic,
  }) : silentChannelEnabled = silentChannelEnabled ?? true;

  final bool notificationsAllowed;
  final bool exactAlarmAllowed;
  final bool fullScreenIntentLikelyAllowed;
  final bool batteryOptimizationIgnored;
  final bool strongAlarmChannelEnabled;
  final ReminderChannelHealth gentleChannel;
  final ReminderChannelHealth prayerChannel;
  final ReminderChannelHealth azkarChannel;
  final ReminderChannelHealth jamaahChannel;
  final ReminderChannelHealth strongAlarmFallbackChannel;
  final ReminderChannelHealth silentChannel;
  final bool silentChannelEnabled;
  final bool? doNotDisturbMayBlock;
  final bool nativeAlarmBridgeAvailable;
  final String? manufacturer;
  final bool canOpenManufacturerSettings;
  final bool hasEnabledAzkarReminders;
  final bool hasEnabledJamaahReminders;
  final int duplicateActiveReminderCount;
  final int? pendingNativeAlarmCount;
  final ReminderTestResult lastTestResult;
  final ReminderTestTimingDiagnostic? timingDiagnostic;

  bool get gentleChannelEnabled => gentleChannel.isHealthy;

  bool get coreChannelsHealthy =>
      strongAlarmChannelEnabled &&
      strongAlarmFallbackChannel.isHealthy &&
      gentleChannelEnabled &&
      prayerChannel.isHealthy &&
      silentChannel.isSilentHealthy;

  bool get optionalChannelsHealthyForEnabledFeatures =>
      (!hasEnabledAzkarReminders || azkarChannel.isHealthy) &&
      (!hasEnabledJamaahReminders || jamaahChannel.isHealthy);

  bool get isReady =>
      notificationsAllowed &&
      exactAlarmAllowed &&
      fullScreenIntentLikelyAllowed &&
      coreChannelsHealthy &&
      optionalChannelsHealthyForEnabledFeatures &&
      nativeAlarmBridgeAvailable;

  List<ReminderReliabilityIssue> get issues {
    final result = <ReminderReliabilityIssue>[];
    if (!notificationsAllowed) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.notifications,
          severity: ReminderReliabilityIssueSeverity.critical,
          action: ReminderReliabilityAction.requestNotifications,
        ),
      );
    }
    if (!exactAlarmAllowed) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.exactAlarm,
          severity: ReminderReliabilityIssueSeverity.critical,
          action: ReminderReliabilityAction.openExactAlarmSettings,
        ),
      );
    }
    if (!fullScreenIntentLikelyAllowed) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.fullScreen,
          severity: ReminderReliabilityIssueSeverity.warning,
          action: ReminderReliabilityAction.openFullScreenIntentSettings,
        ),
      );
    }
    if (!strongAlarmChannelEnabled) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.strongChannel,
          severity: ReminderReliabilityIssueSeverity.critical,
          action: ReminderReliabilityAction.openStrongAlarmChannelSettings,
        ),
      );
    }
    if (!strongAlarmFallbackChannel.isHealthy) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.strongAlarmFallbackChannel,
          severity: ReminderReliabilityIssueSeverity.warning,
          action:
              ReminderReliabilityAction.openStrongAlarmFallbackChannelSettings,
        ),
      );
    }
    if (!gentleChannel.isHealthy) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.gentleChannel,
          severity: ReminderReliabilityIssueSeverity.warning,
          action: ReminderReliabilityAction.openGentleChannelSettings,
        ),
      );
    }
    if (!prayerChannel.isHealthy) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.prayerChannel,
          severity: ReminderReliabilityIssueSeverity.warning,
          action: ReminderReliabilityAction.openPrayerChannelSettings,
        ),
      );
    }
    if (!azkarChannel.isHealthy) {
      result.add(
        ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.azkarChannel,
          severity: hasEnabledAzkarReminders
              ? ReminderReliabilityIssueSeverity.warning
              : ReminderReliabilityIssueSeverity.info,
          action: ReminderReliabilityAction.openAzkarChannelSettings,
        ),
      );
    }
    if (!jamaahChannel.isHealthy) {
      result.add(
        ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.jamaahChannel,
          severity: hasEnabledJamaahReminders
              ? ReminderReliabilityIssueSeverity.warning
              : ReminderReliabilityIssueSeverity.info,
          action: ReminderReliabilityAction.openJamaahChannelSettings,
        ),
      );
    }
    if (!silentChannel.isSilentHealthy) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.silentChannel,
          severity: ReminderReliabilityIssueSeverity.warning,
          action: ReminderReliabilityAction.openSilentChannelSettings,
        ),
      );
    }
    if (!batteryOptimizationIgnored) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.battery,
          severity: ReminderReliabilityIssueSeverity.info,
          action: ReminderReliabilityAction.requestIgnoreBatteryOptimizations,
        ),
      );
    }
    if (doNotDisturbMayBlock == true) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.doNotDisturb,
          severity: ReminderReliabilityIssueSeverity.info,
          action: ReminderReliabilityAction.openAppNotificationSettings,
        ),
      );
    }
    if (!nativeAlarmBridgeAvailable) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.nativeBridge,
          severity: ReminderReliabilityIssueSeverity.warning,
          action: ReminderReliabilityAction.none,
        ),
      );
    }
    if (_manufacturerNeedsBackgroundGuidance(manufacturer)) {
      result.add(
        ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.background,
          severity: ReminderReliabilityIssueSeverity.info,
          action: canOpenManufacturerSettings
              ? ReminderReliabilityAction.openManufacturerSettings
              : ReminderReliabilityAction.openBatteryOptimizationSettings,
        ),
      );
    }
    if (duplicateActiveReminderCount > 0) {
      result.add(
        const ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.duplicateReminders,
          severity: ReminderReliabilityIssueSeverity.warning,
          action: ReminderReliabilityAction.repairDuplicates,
        ),
      );
    }
    return result;
  }

  int get attentionCount => issues
      .where((issue) => issue.severity != ReminderReliabilityIssueSeverity.info)
      .length;

  factory ReminderReliabilityStatus.fromNativeMap(
    Map<dynamic, dynamic> map, {
    ReminderOptionalFeatureUsage optionalFeatureUsage =
        const ReminderOptionalFeatureUsage(),
    int duplicateActiveReminderCount = 0,
    int? pendingNativeAlarmCount,
    ReminderTestResult lastTestResult = ReminderTestResult.notTested,
    ReminderTestTimingDiagnostic? timingDiagnostic,
  }) {
    final gentleChannelEnabled = _boolValue(
      map['gentleChannelEnabled'],
      fallback: true,
    );
    return ReminderReliabilityStatus(
      notificationsAllowed: _boolValue(map['notificationsAllowed']),
      exactAlarmAllowed: _boolValue(map['exactAlarmAllowed']),
      fullScreenIntentLikelyAllowed: _boolValue(
        map['fullScreenIntentLikelyAllowed'],
        fallback: true,
      ),
      batteryOptimizationIgnored: _boolValue(
        map['batteryOptimizationIgnored'],
        fallback: true,
      ),
      strongAlarmChannelEnabled: _boolValue(
        map['strongAlarmChannelEnabled'],
        fallback: true,
      ),
      gentleChannel: ReminderChannelHealth.fromNativeMap(
        map,
        'gentle',
        fallbackHealthy: gentleChannelEnabled,
      ),
      prayerChannel: ReminderChannelHealth.fromNativeMap(
        map,
        'prayer',
        fallbackHealthy: gentleChannelEnabled,
      ),
      azkarChannel: ReminderChannelHealth.fromNativeMap(
        map,
        'azkar',
        fallbackHealthy: gentleChannelEnabled,
      ),
      jamaahChannel: ReminderChannelHealth.fromNativeMap(
        map,
        'jamaah',
        fallbackHealthy: gentleChannelEnabled,
      ),
      strongAlarmFallbackChannel: ReminderChannelHealth.fromNativeMap(
        map,
        'strongAlarmFallback',
      ),
      silentChannel: ReminderChannelHealth.fromNativeMap(
        map,
        'silent',
        fallbackHealthy: true,
        fallbackHasSound: false,
      ),
      silentChannelEnabled: _boolValue(
        map['silentChannelEnabled'],
        fallback: true,
      ),
      doNotDisturbMayBlock: map['doNotDisturbMayBlock'] is bool
          ? map['doNotDisturbMayBlock'] as bool
          : null,
      nativeAlarmBridgeAvailable: _boolValue(map['nativeAlarmBridgeAvailable']),
      manufacturer: map['manufacturer'] as String?,
      canOpenManufacturerSettings: _boolValue(
        map['canOpenManufacturerSettings'],
      ),
      hasEnabledAzkarReminders: optionalFeatureUsage.hasEnabledAzkarReminders,
      hasEnabledJamaahReminders: optionalFeatureUsage.hasEnabledJamaahReminders,
      duplicateActiveReminderCount: duplicateActiveReminderCount,
      pendingNativeAlarmCount: pendingNativeAlarmCount,
      lastTestResult: lastTestResult,
      timingDiagnostic: timingDiagnostic,
    );
  }
}

class ReminderReliabilityIssue {
  const ReminderReliabilityIssue({
    required this.type,
    required this.severity,
    required this.action,
  });

  final ReminderReliabilityIssueType type;
  final ReminderReliabilityIssueSeverity severity;
  final ReminderReliabilityAction action;
}

enum ReminderReliabilityIssueType {
  notifications,
  exactAlarm,
  battery,
  fullScreen,
  strongChannel,
  strongAlarmFallbackChannel,
  gentleChannel,
  prayerChannel,
  azkarChannel,
  jamaahChannel,
  silentChannel,
  background,
  doNotDisturb,
  nativeBridge,
  duplicateReminders,
  pendingAlarms,
  lastTest,
}

enum ReminderReliabilityIssueSeverity { critical, warning, info }

enum ReminderReliabilityAction {
  none,
  requestNotifications,
  openAppNotificationSettings,
  openExactAlarmSettings,
  openBatteryOptimizationSettings,
  requestIgnoreBatteryOptimizations,
  openFullScreenIntentSettings,
  openStrongAlarmChannelSettings,
  openStrongAlarmFallbackChannelSettings,
  openGentleChannelSettings,
  openPrayerChannelSettings,
  openAzkarChannelSettings,
  openJamaahChannelSettings,
  openSilentChannelSettings,
  openManufacturerSettings,
  openManufacturerOtherPermissions,
  repairDuplicates,
}

enum ReminderTestType { silent, gentle, strong }

class ReminderTestTimingDiagnostic {
  const ReminderTestTimingDiagnostic({
    required this.testType,
    required this.requestedAt,
    required this.expectedTriggerAt,
    this.actualTriggerAt,
    this.failureReason,
    this.notificationScheduled,
    this.standardWakeScheduled,
  });

  final ReminderTestType testType;
  final DateTime requestedAt;
  final DateTime expectedTriggerAt;
  final DateTime? actualTriggerAt;
  final String? failureReason;
  final bool? notificationScheduled;
  final bool? standardWakeScheduled;

  Duration? get drift => actualTriggerAt?.difference(expectedTriggerAt);

  bool get isWaiting {
    if (actualTriggerAt != null) return false;
    final now = DateTime.now();
    return now.isBefore(expectedTriggerAt.add(const Duration(seconds: 15)));
  }

  bool get hasFailed {
    if (actualTriggerAt != null) return false;
    final now = DateTime.now();
    return now.isAfter(expectedTriggerAt.add(const Duration(seconds: 15)));
  }
}

enum ReminderTestResult { passed, failed, notTested }

bool _boolValue(Object? value, {bool fallback = false}) {
  return value is bool ? value : fallback;
}

bool _manufacturerNeedsBackgroundGuidance(String? manufacturer) {
  final normalized = manufacturer?.toLowerCase().trim() ?? '';
  if (normalized.isEmpty) return false;
  const affected = [
    'xiaomi',
    'redmi',
    'poco',
    'oppo',
    'vivo',
    'realme',
    'huawei',
    'honor',
    'tecno',
    'infinix',
    'itel',
    'samsung',
  ];
  return affected.any(normalized.contains);
}
