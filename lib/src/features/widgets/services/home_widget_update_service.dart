import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/locale_controller.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/providers/hijri_offset_provider.dart';
import '../../../shared/providers/minute_ticker_provider.dart';
import '../../home/presentation/providers/today_dashboard_providers.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/data/prayer_time_service.dart';
import '../../prayer/data/prayer_time_models.dart';
import '../../prayer/domain/prayer_window_resolver.dart';
import 'amal_widget_snapshot_service.dart';
import 'dhikir_widget_snapshot_service.dart';
import 'prayer_widget_snapshot_service.dart';
import 'routine_widget_snapshot_service.dart';
import 'widget_action_sync_service.dart';

final homeWidgetUpdateServiceProvider = Provider<HomeWidgetUpdateService>(
  (ref) => HomeWidgetUpdateService(ref),
);

final homeWidgetRefreshBindingsProvider = Provider<void>((ref) {
  if (kIsWeb || !Platform.isAndroid) return;

  void scheduleRefresh() {
    unawaited(ref.read(homeWidgetUpdateServiceProvider).syncAndRefresh());
  }

  scheduleRefresh();

  ref
    ..listen(localeControllerProvider, (_, _) => scheduleRefresh())
    ..listen(themeControllerProvider, (_, _) => scheduleRefresh())
    ..listen(jumuahTrackingEnabledProvider, (_, _) => scheduleRefresh())
    ..listen(prayerTimeSettingsProvider, (_, _) => scheduleRefresh())
    ..listen(hijriOffsetProvider, (_, _) => scheduleRefresh())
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
  HomeWidgetUpdateService(this._ref, {@visibleForTesting bool? isAndroid})
    : _isAndroid = isAndroid ?? (!kIsWeb && Platform.isAndroid);

  static const _channel = MethodChannel('iam/prayer_widget');

  final Ref _ref;
  final bool _isAndroid;
  Future<void>? _inFlight;
  bool _rerunRequested = false;
  String? _lastScheduleSignature;
  bool _pausedForSignOut = false;

  Future<void> pauseForSignOut() async {
    _pausedForSignOut = true;
    await _inFlight;
  }

  void resumeAfterSignOutAttempt() {
    _pausedForSignOut = false;
  }

  /// A request made while a refresh is running is not dropped: one more
  /// refresh runs right after it, so the last change (a fast second toggle)
  /// reaches the widget without waiting for the minute tick.
  Future<void> syncAndRefresh() {
    if (_pausedForSignOut) return Future.value();
    final current = _inFlight;
    if (current != null) {
      _rerunRequested = true;
      return current;
    }

    final task = _runCoalesced();
    _inFlight = task.whenComplete(() => _inFlight = null);
    return _inFlight!;
  }

  Future<void> _runCoalesced() async {
    do {
      _rerunRequested = false;
      await _syncAndRefresh();
    } while (_rerunRequested && !_pausedForSignOut);
  }

  @visibleForTesting
  Future<void> Function()? debugSyncAndRefreshOverride;

  Future<void> _syncAndRefresh() async {
    final override = debugSyncAndRefreshOverride;
    if (override != null) return override();
    if (!_isAndroid) return;
    await _ref.read(widgetActionSyncServiceProvider).syncPendingWidgetActions();
    await scheduleHomeWidgetMidnightRefresh();
    await schedulePrayerWidgetRefreshes();
  }

  Future<void> refreshOnly() async {
    if (!_isAndroid) return;
    await _ref.read(prayerWidgetSnapshotServiceProvider).refreshSnapshot();
    await _ref.read(amalWidgetSnapshotServiceProvider).refreshSnapshot();
    await _ref.read(dhikirWidgetSnapshotServiceProvider).refreshSnapshot();
    await _ref.read(routineWidgetSnapshotServiceProvider).refreshSnapshot();
    await scheduleHomeWidgetMidnightRefresh();
    await schedulePrayerWidgetRefreshes();
  }

  Future<void> scheduleHomeWidgetMidnightRefresh() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('scheduleHomeWidgetMidnightRefresh');
    } catch (_) {
      // Native midnight refresh is best-effort; foreground refresh still works.
    }
  }

  Future<void> schedulePrayerWidgetRefreshes() async {
    if (!_isAndroid) return;

    try {
      final today = AppDateUtils.dateOnly(DateTime.now());
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      final result = await _ref.read(prayerTimesProvider(today).future);
      final times = result?.times;
      final tomorrowTimes = (await _ref.read(
        prayerTimesProvider(tomorrow).future,
      ))?.times;
      if (times == null) {
        // Clear first, so a failed cancel can't make a later schedule look
        // like a repeat.
        _lastScheduleSignature = null;
        await _channel.invokeMethod<void>('cancelPrayerWidgetRefreshes');
        return;
      }

      final transitionTimes = prayerWidgetTransitionTimesMillis(
        times,
        tomorrowTimes,
        DateTime.now(),
      );
      final signature = transitionTimes.join(',');
      if (signature == _lastScheduleSignature) return;

      await _channel.invokeMethod<void>('schedulePrayerWidgetRefreshes', {
        'transitionTimesMillis': transitionTimes,
      });
      // Remember the set only once native code has accepted it, so a failed
      // call is retried on the next refresh instead of being skipped.
      _lastScheduleSignature = signature;
    } catch (_) {
      // Widget refresh alarms are best-effort; normal app use still refreshes.
    }
  }
}

/// Moments the prayer widget's content changes: the start of every prayer
/// window (including the forbidden, Ishraq, Chasht and night windows) plus the
/// next midnight. The widget is refreshed at each of them, so it switches
/// state on time even while the app is closed. Mirrors what the native engine
/// schedules for days it calculates itself.
///
/// Every moment still ahead of [now] is kept, however close: native code
/// replaces the whole alarm set with this list, so a boundary left out here
/// would get no refresh at all.
List<int> prayerWidgetTransitionTimesMillis(
  DailyPrayerTimes times,
  DailyPrayerTimes? tomorrowTimes,
  DateTime now,
) {
  final date = AppDateUtils.dateOnly(times.date);
  final nextMidnight = DateTime(date.year, date.month, date.day + 1);

  final transitions = <DateTime>[
    for (final window in const PrayerWindowResolver().resolveWindows(
      times,
      tomorrowTimes,
    ))
      window.startTime,
    nextMidnight,
  ];

  return transitions
      .where((time) => time.isAfter(now) && !time.isAfter(nextMidnight))
      .map((time) => time.millisecondsSinceEpoch)
      .toSet()
      .toList()
    ..sort();
}
