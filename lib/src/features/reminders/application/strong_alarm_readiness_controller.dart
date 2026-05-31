import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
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

class StrongAlarmReliabilityPreferences {
  const StrongAlarmReliabilityPreferences({
    required this.showBatteryOptimizationGuidance,
    required this.showAutoStartGuidance,
    required this.strictReliabilityWarnings,
  });

  static const defaults = StrongAlarmReliabilityPreferences(
    showBatteryOptimizationGuidance: true,
    showAutoStartGuidance: true,
    strictReliabilityWarnings: false,
  );

  final bool showBatteryOptimizationGuidance;
  final bool showAutoStartGuidance;
  final bool strictReliabilityWarnings;
}

const _batteryGuidanceKey = 'strong_alarm_show_battery_optimization_guidance';
const _autoStartGuidanceKey = 'strong_alarm_show_autostart_guidance';
const _strictWarningsKey = 'strong_alarm_strict_reliability_warnings';

final strongAlarmReliabilityPreferencesProvider =
    AsyncNotifierProvider<
      StrongAlarmReliabilityPreferencesController,
      StrongAlarmReliabilityPreferences
    >(StrongAlarmReliabilityPreferencesController.new);

class StrongAlarmReliabilityPreferencesController
    extends AsyncNotifier<StrongAlarmReliabilityPreferences> {
  @override
  Future<StrongAlarmReliabilityPreferences> build() => _load();

  Future<void> setShowBatteryOptimizationGuidance(bool value) async {
    await _saveBool(_batteryGuidanceKey, value);
  }

  Future<void> setShowAutoStartGuidance(bool value) async {
    await _saveBool(_autoStartGuidanceKey, value);
  }

  Future<void> setStrictReliabilityWarnings(bool value) async {
    await _saveBool(_strictWarningsKey, value);
  }

  Future<StrongAlarmReliabilityPreferences> _load() async {
    final db = ref.read(appDatabaseProvider);
    final defaults = StrongAlarmReliabilityPreferences.defaults;
    return StrongAlarmReliabilityPreferences(
      showBatteryOptimizationGuidance: await _readBool(
        db,
        _batteryGuidanceKey,
        defaults.showBatteryOptimizationGuidance,
      ),
      showAutoStartGuidance: await _readBool(
        db,
        _autoStartGuidanceKey,
        defaults.showAutoStartGuidance,
      ),
      strictReliabilityWarnings: await _readBool(
        db,
        _strictWarningsKey,
        defaults.strictReliabilityWarnings,
      ),
    );
  }

  Future<void> _saveBool(String key, bool value) async {
    final db = ref.read(appDatabaseProvider);
    await db
        .into(db.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: key,
            value: value ? 'true' : 'false',
            updatedAt: Value(DateTime.now()),
          ),
        );
    state = await AsyncValue.guard(_load);
  }

  Future<bool> _readBool(AppDatabase db, String key, bool fallback) async {
    final row = await (db.select(
      db.appSettings,
    )..where((setting) => setting.key.equals(key))).getSingleOrNull();
    final value = row?.value.toLowerCase();
    if (value == 'true') return true;
    if (value == 'false') return false;
    return fallback;
  }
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
