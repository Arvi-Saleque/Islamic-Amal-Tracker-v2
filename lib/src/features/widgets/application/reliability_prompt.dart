import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/widgets/home_widget_data_contract.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../reminders/data/reminder_notification_service.dart';
import '../../reminders/data/reminder_repository.dart';

/// Why the reliability prompt is being considered.
enum ReliabilityPromptTrigger {
  /// The app was opened (shows once per installed version, then on snooze
  /// expiry).
  appStart,

  /// The user just added the prayer widget to the home screen.
  widgetAdded,
}

/// After this many "Later" answers the prompt is only offered from Settings.
const maxReliabilityPromptDismissals = 3;

/// How long "Later" keeps the prompt away.
const reliabilityPromptSnooze = Duration(days: 7);

/// Phone brands whose battery savers stop background work of closed apps
/// unless the user allows auto-start / background activity.
const _aggressiveBatteryBrands = [
  'xiaomi',
  'redmi',
  'poco',
  'oppo',
  'realme',
  'oneplus',
  'vivo',
  'iqoo',
  'samsung',
  'huawei',
  'honor',
  'tecno',
  'infinix',
  'itel',
];

bool isAggressiveBatteryBrand(String? manufacturer) {
  final brand = manufacturer?.toLowerCase().trim() ?? '';
  if (brand.isEmpty) return false;
  return _aggressiveBatteryBrands.any(brand.contains);
}

/// What the device and the user's setup look like right now.
class ReliabilityDeviceState {
  const ReliabilityDeviceState({
    required this.exactAlarmAllowed,
    required this.batteryOptimizationIgnored,
    required this.manufacturer,
    required this.hasPrayerWidget,
    required this.hasPrayerReminders,
    this.fullScreenIntentAllowed = true,
    this.hasFullScreenReminders = false,
  });

  final bool exactAlarmAllowed;
  final bool batteryOptimizationIgnored;
  final String? manufacturer;
  final bool hasPrayerWidget;
  final bool hasPrayerReminders;

  /// Android 14+ can withhold the full-screen permission. Only matters when
  /// a Silent/Gentle full-screen reminder is in use.
  final bool fullScreenIntentAllowed;
  final bool hasFullScreenReminders;

  bool get fullScreenNeedsAttention =>
      hasFullScreenReminders && !fullScreenIntentAllowed;

  /// Only people who rely on on-time background work are asked.
  bool get isEligible => hasPrayerWidget || hasPrayerReminders;

  bool get autoStartRelevant => isAggressiveBatteryBrand(manufacturer);
}

/// What the user answered before (persisted).
class ReliabilityPromptHistory {
  const ReliabilityPromptHistory({
    this.lastPromptedBuild,
    this.snoozedUntil,
    this.dismissCount = 0,
    this.neverAgain = false,
    this.autoStartAcknowledged = false,
  });

  final String? lastPromptedBuild;
  final DateTime? snoozedUntil;
  final int dismissCount;
  final bool neverAgain;
  final bool autoStartAcknowledged;
}

/// Whether anything in the prompt still needs the user's action.
bool reliabilityNeedsAttention(
  ReliabilityDeviceState device,
  ReliabilityPromptHistory history,
) {
  return !device.exactAlarmAllowed ||
      !device.batteryOptimizationIgnored ||
      device.fullScreenNeedsAttention ||
      (device.autoStartRelevant && !history.autoStartAcknowledged);
}

/// The single rule deciding whether to show the reliability prompt.
///
/// * Never for people without the prayer widget or prayer reminders, never
///   when everything is already set up, never after "Don't show again".
/// * Right after the widget is added: always (that is when it makes sense).
/// * On app start: once per installed version (so after every update and,
///   for new users, once they start using the widget/reminders), and again
///   when a "Later" snooze runs out — at most [maxReliabilityPromptDismissals]
///   times in total.
bool shouldShowReliabilityPrompt({
  required ReliabilityPromptTrigger trigger,
  required ReliabilityDeviceState device,
  required ReliabilityPromptHistory history,
  required String currentBuild,
  required DateTime now,
}) {
  if (!device.isEligible || history.neverAgain) return false;
  if (!reliabilityNeedsAttention(device, history)) return false;

  if (trigger == ReliabilityPromptTrigger.widgetAdded) return true;

  if (history.dismissCount >= maxReliabilityPromptDismissals) return false;
  final snoozedUntil = history.snoozedUntil;
  if (snoozedUntil != null && now.isBefore(snoozedUntil)) return false;
  if (history.lastPromptedBuild != currentBuild) return true;
  return snoozedUntil != null; // snooze ran out
}

/// Persists [ReliabilityPromptHistory] in shared preferences.
class ReliabilityPromptStore {
  const ReliabilityPromptStore(this._prefs);

  final SharedPreferences _prefs;

  static const _lastBuildKey = 'reliability_prompt.last_build';
  static const _snoozedUntilKey = 'reliability_prompt.snoozed_until';
  static const _dismissCountKey = 'reliability_prompt.dismiss_count';
  static const _neverAgainKey = 'reliability_prompt.never_again';
  static const _autoStartAckKey = 'reliability_prompt.auto_start_ack';

  ReliabilityPromptHistory read() {
    final snoozedMillis = _prefs.getInt(_snoozedUntilKey);
    return ReliabilityPromptHistory(
      lastPromptedBuild: _prefs.getString(_lastBuildKey),
      snoozedUntil: snoozedMillis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(snoozedMillis),
      dismissCount: _prefs.getInt(_dismissCountKey) ?? 0,
      neverAgain: _prefs.getBool(_neverAgainKey) ?? false,
      autoStartAcknowledged: _prefs.getBool(_autoStartAckKey) ?? false,
    );
  }

  Future<void> markShown(String build) async {
    await _prefs.setString(_lastBuildKey, build);
    await _prefs.remove(_snoozedUntilKey);
  }

  Future<void> snooze(DateTime now) async {
    await _prefs.setInt(
      _snoozedUntilKey,
      now.add(reliabilityPromptSnooze).millisecondsSinceEpoch,
    );
    await _prefs.setInt(_dismissCountKey, read().dismissCount + 1);
  }

  Future<void> neverAgain() => _prefs.setBool(_neverAgainKey, true);

  Future<void> acknowledgeAutoStart() => _prefs.setBool(_autoStartAckKey, true);
}

final reliabilityPromptStoreProvider = Provider<ReliabilityPromptStore>((ref) {
  return ReliabilityPromptStore(ref.watch(sharedPreferencesProvider));
});

/// Reads the live [ReliabilityDeviceState] from the platform.
typedef ReliabilityDeviceProbe = Future<ReliabilityDeviceState?> Function();

final reliabilityDeviceProbeProvider = Provider<ReliabilityDeviceProbe>((ref) {
  return () async {
    if (kIsWeb || !Platform.isAndroid) return null;
    final notifications = ref.read(reminderNotificationServiceProvider);
    final installed = await HomeWidget.getInstalledWidgets();
    final reminders = ref.read(reminderRepositoryProvider);
    final prayerRules = await reminders.getPrayerRelativeRules();
    final enabledRules = await reminders.watchEnabledRules().first;
    return ReliabilityDeviceState(
      exactAlarmAllowed: await notifications.canScheduleExactAlarms(),
      batteryOptimizationIgnored: await notifications
          .isIgnoringBatteryOptimizations(),
      manufacturer: await notifications.getDeviceManufacturer(),
      hasPrayerWidget: installed.any(
        (widget) =>
            widget.androidClassName ==
            HomeWidgetDataContract.prayerAndroidWidgetQualifiedName,
      ),
      hasPrayerReminders: prayerRules.isNotEmpty,
      fullScreenIntentAllowed: await notifications.canUseFullScreenIntent(),
      hasFullScreenReminders: enabledRules.any(
        (rule) => isFullScreenDeliveryModeValue(rule.deliveryMode),
      ),
    );
  };
});

/// The installed build number, e.g. `40`.
final appBuildNumberProvider = FutureProvider<String>((ref) async {
  return (await PackageInfo.fromPlatform()).buildNumber;
});

/// Decides whether to show the prompt now and records that it was shown.
final reliabilityPromptCoordinatorProvider =
    Provider<ReliabilityPromptCoordinator>(ReliabilityPromptCoordinator.new);

class ReliabilityPromptCoordinator {
  ReliabilityPromptCoordinator(this._ref);

  final Ref _ref;

  Future<bool> shouldShow(
    ReliabilityPromptTrigger trigger, {
    DateTime? now,
  }) async {
    try {
      final device = await _ref.read(reliabilityDeviceProbeProvider)();
      if (device == null) return false;
      final store = _ref.read(reliabilityPromptStoreProvider);
      final build = await _ref.read(appBuildNumberProvider.future);
      final show = shouldShowReliabilityPrompt(
        trigger: trigger,
        device: device,
        history: store.read(),
        currentBuild: build,
        now: now ?? DateTime.now(),
      );
      if (show) await store.markShown(build);
      return show;
    } catch (_) {
      // Never let the prompt break the app; it is retried next time.
      return false;
    }
  }
}
