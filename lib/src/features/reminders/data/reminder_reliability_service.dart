import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'reminder_notification_service.dart';

final reminderReliabilityServiceProvider = Provider<ReminderReliabilityService>(
  (ref) {
    return ReminderReliabilityService(
      notificationService: ref.watch(reminderNotificationServiceProvider),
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
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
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

  Future<bool> dismissReliabilityTestAlarm() {
    return ref
        .read(reminderReliabilityServiceProvider)
        .dismissReliabilityTestAlarm();
  }
}

class ReminderReliabilityService {
  ReminderReliabilityService({
    required ReminderNotificationService notificationService,
  }) : _notificationService = notificationService;

  static const MethodChannel _nativeAlarmChannel = MethodChannel(
    'iam/native_alarm',
  );

  static const String testAlarmRuleId = 'reminder_reliability_test_alarm';

  final ReminderNotificationService _notificationService;

  Future<ReminderReliabilityStatus> getStatus() async {
    await _notificationService.initialize();
    try {
      final raw = await _nativeAlarmChannel.invokeMethod<Map<dynamic, dynamic>>(
        'getReminderReliabilityStatus',
      );
      if (raw != null) {
        return ReminderReliabilityStatus.fromNativeMap(raw);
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
      gentleChannelEnabled: true,
      silentChannelEnabled: true,
      doNotDisturbMayBlock: null,
      nativeAlarmBridgeAvailable: false,
      manufacturer: manufacturer,
      canOpenManufacturerSettings: canOpenManufacturerSettings,
    );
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
      case ReminderReliabilityAction.openGentleChannelSettings:
        await _notificationService.openNotificationChannelSettings(
          ReminderNotificationService.channelGentle,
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

class ReminderReliabilityStatus {
  const ReminderReliabilityStatus({
    required this.notificationsAllowed,
    required this.exactAlarmAllowed,
    required this.fullScreenIntentLikelyAllowed,
    required this.batteryOptimizationIgnored,
    required this.strongAlarmChannelEnabled,
    required this.gentleChannelEnabled,
    required this.silentChannelEnabled,
    required this.doNotDisturbMayBlock,
    required this.nativeAlarmBridgeAvailable,
    this.manufacturer,
    this.canOpenManufacturerSettings = false,
  });

  final bool notificationsAllowed;
  final bool exactAlarmAllowed;
  final bool fullScreenIntentLikelyAllowed;
  final bool batteryOptimizationIgnored;
  final bool strongAlarmChannelEnabled;
  final bool gentleChannelEnabled;
  final bool silentChannelEnabled;
  final bool? doNotDisturbMayBlock;
  final bool nativeAlarmBridgeAvailable;
  final String? manufacturer;
  final bool canOpenManufacturerSettings;

  bool get isReady =>
      notificationsAllowed &&
      exactAlarmAllowed &&
      fullScreenIntentLikelyAllowed &&
      strongAlarmChannelEnabled &&
      gentleChannelEnabled &&
      silentChannelEnabled &&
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
    if (!gentleChannelEnabled || !silentChannelEnabled) {
      result.add(
        ReminderReliabilityIssue(
          type: ReminderReliabilityIssueType.channels,
          severity: ReminderReliabilityIssueSeverity.warning,
          action: !gentleChannelEnabled
              ? ReminderReliabilityAction.openGentleChannelSettings
              : ReminderReliabilityAction.openSilentChannelSettings,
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

  factory ReminderReliabilityStatus.fromNativeMap(Map<dynamic, dynamic> map) {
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
      gentleChannelEnabled: _boolValue(
        map['gentleChannelEnabled'],
        fallback: true,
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
  channels,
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
  openGentleChannelSettings,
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
