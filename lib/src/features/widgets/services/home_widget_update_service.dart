import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/locale_controller.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/providers/minute_ticker_provider.dart';
import '../../home/presentation/providers/today_dashboard_providers.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/data/prayer_time_service.dart';
import '../../prayer/data/prayer_time_models.dart';
import 'amal_widget_snapshot_service.dart';
import 'dhikir_widget_snapshot_service.dart';
import 'prayer_widget_snapshot_service.dart';
import 'widget_action_sync_service.dart';

final homeWidgetUpdateServiceProvider = Provider<HomeWidgetUpdateService>(
  (ref) => HomeWidgetUpdateService(ref),
);

final homeWidgetRefreshBindingsProvider = Provider<void>((ref) {
  if (!Platform.isAndroid) return;

  void scheduleRefresh() {
    unawaited(ref.read(homeWidgetUpdateServiceProvider).syncAndRefresh());
  }

  scheduleRefresh();

  ref
    ..listen(localeControllerProvider, (_, _) => scheduleRefresh())
    ..listen(themeControllerProvider, (_, _) => scheduleRefresh())
    ..listen(jumuahTrackingEnabledProvider, (_, _) => scheduleRefresh())
    ..listen(prayerTimeSettingsProvider, (_, _) => scheduleRefresh())
    ..listen(todayPrayerLogsProvider, (_, _) => scheduleRefresh())
    ..listen(todayAmalItemsProvider, (_, _) => scheduleRefresh())
    ..listen(todayAmalLogsProvider, (_, _) => scheduleRefresh())
    ..listen(todayDhikrItemsProvider, (_, _) => scheduleRefresh())
    ..listen(todayDhikrLogsProvider, (_, _) => scheduleRefresh())
    ..listen(minuteTickerProvider, (_, _) => scheduleRefresh());

  final today = AppDateUtils.dateOnly(DateTime.now());
  ref.listen(prayerTimesProvider(today), (_, _) => scheduleRefresh());
});

class HomeWidgetUpdateService {
  HomeWidgetUpdateService(this._ref);

  static const _channel = MethodChannel('iam/prayer_widget');

  final Ref _ref;
  Future<void>? _inFlight;
  String? _lastScheduleSignature;
  bool _pausedForSignOut = false;

  Future<void> pauseForSignOut() async {
    _pausedForSignOut = true;
    await _inFlight;
  }

  void resumeAfterSignOutAttempt() {
    _pausedForSignOut = false;
  }

  Future<void> syncAndRefresh() {
    if (_pausedForSignOut) return Future.value();
    final current = _inFlight;
    if (current != null) return current;

    final task = _syncAndRefresh();
    _inFlight = task.whenComplete(() => _inFlight = null);
    return _inFlight!;
  }

  Future<void> _syncAndRefresh() async {
    if (!Platform.isAndroid) return;
    await _ref.read(widgetActionSyncServiceProvider).syncPendingWidgetActions();
    await scheduleHomeWidgetMidnightRefresh();
    await schedulePrayerWidgetRefreshes();
  }

  Future<void> refreshOnly() async {
    if (!Platform.isAndroid) return;
    await _ref.read(prayerWidgetSnapshotServiceProvider).refreshSnapshot();
    await _ref.read(amalWidgetSnapshotServiceProvider).refreshSnapshot();
    await _ref.read(dhikirWidgetSnapshotServiceProvider).refreshSnapshot();
    await scheduleHomeWidgetMidnightRefresh();
    await schedulePrayerWidgetRefreshes();
  }

  Future<void> scheduleHomeWidgetMidnightRefresh() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('scheduleHomeWidgetMidnightRefresh');
    } catch (_) {
      // Native midnight refresh is best-effort; foreground refresh still works.
    }
  }

  Future<void> schedulePrayerWidgetRefreshes() async {
    if (!Platform.isAndroid) return;

    try {
      final today = AppDateUtils.dateOnly(DateTime.now());
      final result = await _ref.read(prayerTimesProvider(today).future);
      final times = result?.times;
      if (times == null) {
        await _channel.invokeMethod<void>('cancelPrayerWidgetRefreshes');
        _lastScheduleSignature = null;
        return;
      }

      final transitionTimes = _transitionTimesMillis(times);
      final signature = transitionTimes.join(',');
      if (signature == _lastScheduleSignature) return;

      _lastScheduleSignature = signature;
      await _channel.invokeMethod<void>('schedulePrayerWidgetRefreshes', {
        'transitionTimesMillis': transitionTimes,
      });
    } catch (_) {
      // Widget refresh alarms are best-effort; normal app use still refreshes.
    }
  }
}

List<int> _transitionTimesMillis(DailyPrayerTimes times) {
  final now = DateTime.now();
  final date = AppDateUtils.dateOnly(times.date);

  DateTime at(TimeOfDay tod) {
    return DateTime(date.year, date.month, date.day, tod.hour, tod.minute);
  }

  final transitions = <DateTime>[
    at(times.fajr),
    at(times.sunrise),
    at(times.dhuhr),
    at(times.asr),
    at(times.maghrib),
    at(times.isha),
    date.add(const Duration(days: 1)),
  ];

  return transitions
      .where((time) => time.isAfter(now.add(const Duration(seconds: 30))))
      .map((time) => time.millisecondsSinceEpoch)
      .toSet()
      .toList()
    ..sort();
}
