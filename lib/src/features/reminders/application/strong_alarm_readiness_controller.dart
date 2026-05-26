import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/reminder_notification_service.dart';

enum StrongAlarmRequirementStatus { granted, missing, unknown }

class StrongAlarmReadiness {
  const StrongAlarmReadiness({
    required this.notificationsAllowed,
    required this.exactAlarmAllowed,
    required this.fullScreenIntentAllowed,
    required this.alarmChannelHighImportance,
    required this.batteryOptimizationIgnored,
    required this.canOpenAutoStartSettings,
    this.manufacturer,
  });

  final bool notificationsAllowed;
  final bool exactAlarmAllowed;
  final bool fullScreenIntentAllowed;
  final bool alarmChannelHighImportance;
  final bool batteryOptimizationIgnored;
  final bool canOpenAutoStartSettings;
  final String? manufacturer;

  bool get requiredReady =>
      notificationsAllowed &&
      exactAlarmAllowed &&
      fullScreenIntentAllowed &&
      alarmChannelHighImportance;

  bool get recommendedReady =>
      batteryOptimizationIgnored && !canOpenAutoStartSettings;
}

final strongAlarmReadinessProvider =
    AsyncNotifierProvider<StrongAlarmReadinessController, StrongAlarmReadiness>(
      StrongAlarmReadinessController.new,
    );

class StrongAlarmReadinessController extends AsyncNotifier<StrongAlarmReadiness>
    with WidgetsBindingObserver {
  @override
  Future<StrongAlarmReadiness> build() async {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
    });
    return _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refresh());
    }
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_load);
  }

  Future<void> requestNotifications() async {
    final service = ref.read(reminderNotificationServiceProvider);
    await service.requestNotificationPermission();
    await refresh();
  }

  Future<void> openExactAlarmSettings() async {
    await ref
        .read(reminderNotificationServiceProvider)
        .openExactAlarmSettings();
  }

  Future<void> openFullScreenIntentSettings() async {
    await ref
        .read(reminderNotificationServiceProvider)
        .openFullScreenIntentSettings();
  }

  Future<void> openAlarmNotificationChannelSettings() async {
    await ref
        .read(reminderNotificationServiceProvider)
        .openAlarmNotificationChannelSettings();
  }

  Future<void> openBatteryOptimizationSettings() async {
    await ref
        .read(reminderNotificationServiceProvider)
        .openBatteryOptimizationSettings();
  }

  Future<void> openManufacturerAutoStartSettings() async {
    await ref
        .read(reminderNotificationServiceProvider)
        .openManufacturerAutoStartSettings();
  }

  Future<StrongAlarmReadiness> _load() async {
    final service = ref.read(reminderNotificationServiceProvider);
    await service.initialize();

    final values = await Future.wait<Object?>([
      service.areNotificationsAllowed(),
      service.canScheduleExactAlarms(),
      service.canUseFullScreenIntent(),
      service.isAlarmChannelHighImportance(),
      service.isIgnoringBatteryOptimizations(),
      service.canOpenManufacturerAutoStartSettings(),
      service.getDeviceManufacturer(),
    ]);

    return StrongAlarmReadiness(
      notificationsAllowed: values[0] as bool? ?? false,
      exactAlarmAllowed: values[1] as bool? ?? false,
      fullScreenIntentAllowed: values[2] as bool? ?? false,
      alarmChannelHighImportance: values[3] as bool? ?? false,
      batteryOptimizationIgnored: values[4] as bool? ?? true,
      canOpenAutoStartSettings: values[5] as bool? ?? false,
      manufacturer: values[6] as String?,
    );
  }
}
