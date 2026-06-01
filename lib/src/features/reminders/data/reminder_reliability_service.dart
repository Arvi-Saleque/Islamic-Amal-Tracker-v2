import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'reminder_notification_service.dart';
import 'reminder_repository.dart';

final reminderReliabilityServiceProvider = Provider<ReminderReliabilityService>(
  (ref) {
    return ReminderReliabilityService(
      notificationService: ref.watch(reminderNotificationServiceProvider),
      reminderRepository: ref.watch(reminderRepositoryProvider),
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

  Future<void> refresh() async {
    state = const AsyncValue.loading();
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
  }) {
    return ref
        .read(reminderReliabilityServiceProvider)
        .scheduleTestAlarm(
          title: title,
          body: body,
          dismissLabel: dismissLabel,
          snoozeLabel: snoozeLabel,
        );
  }

  Future<bool> cancelTestAlarm() {
    return ref.read(reminderReliabilityServiceProvider).cancelTestAlarm();
  }

  Future<ReminderScheduleResult> showSilentTest({
    required String title,
    required String body,
  }) {
    return ref
        .read(reminderReliabilityServiceProvider)
        .showSilentTest(title: title, body: body);
  }

  Future<ReminderScheduleResult> showGentleTest({
    required String title,
    required String body,
  }) {
    return ref
        .read(reminderReliabilityServiceProvider)
        .showGentleTest(title: title, body: body);
  }

  Future<bool> dismissReliabilityTestAlarm() {
    return ref
        .read(reminderReliabilityServiceProvider)
        .dismissReliabilityTestAlarm();
  }
}

class ReminderReliabilityService {
  ReminderReliabilityService({
    required ReminderNotificationService notificationService,
    required ReminderRepository reminderRepository,
  }) : _notificationService = notificationService,
       _reminderRepository = reminderRepository;

  static const MethodChannel _nativeAlarmChannel = MethodChannel(
    'iam/native_alarm',
  );

  static const String testAlarmRuleId = 'reminder_reliability_test_alarm';

  final ReminderNotificationService _notificationService;
  final ReminderRepository _reminderRepository;

  Future<ReminderReliabilityStatus> getStatus() async {
    await _notificationService.initialize();
    final optionalFeatureUsage = await _loadOptionalFeatureUsage();
    try {
      final raw = await _nativeAlarmChannel.invokeMethod<Map<dynamic, dynamic>>(
        'getReminderReliabilityStatus',
      );
      if (raw != null) {
        return ReminderReliabilityStatus.fromNativeMap(
          raw,
          optionalFeatureUsage: optionalFeatureUsage,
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
      case ReminderReliabilityAction.none:
        break;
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
            'title': title,
            'body': body,
            'dismissLabel': dismissLabel,
            'snoozeLabel': snoozeLabel,
          });
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> cancelTestAlarm() async {
    try {
      final result = await _nativeAlarmChannel.invokeMethod<bool>(
        'cancelReliabilityTestAlarm',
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
      return await _notificationService.showSilentTest(
        title: title,
        body: body,
      );
    } catch (_) {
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
      return await _notificationService.showGentleTest(
        title: title,
        body: body,
      );
    } catch (_) {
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
        {'ruleId': testAlarmRuleId},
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
    return result;
  }

  int get attentionCount => issues
      .where((issue) => issue.severity != ReminderReliabilityIssueSeverity.info)
      .length;

  factory ReminderReliabilityStatus.fromNativeMap(
    Map<dynamic, dynamic> map, {
    ReminderOptionalFeatureUsage optionalFeatureUsage =
        const ReminderOptionalFeatureUsage(),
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
}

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
