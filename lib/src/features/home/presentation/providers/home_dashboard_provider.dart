import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../../../prayer/presentation/widgets/prayer_helpers.dart';
import '../../../tracker/presentation/dhikr/widgets/dhikr_helpers.dart';
import '../../../stats/data/stats_repository_provider.dart';
import '../../presentation/providers/today_dashboard_providers.dart';
import '../models/home_dashboard_data.dart';
import 'home_date_provider.dart';
import 'home_insight_provider.dart';

import '../../../prayer/data/prayer_location_service.dart';

// ─── Prayer summary ───────────────────────────────────────────────────────────

final homePrayerSummaryProvider = Provider<AsyncValue<HomePrayerSummary>>((
  ref,
) {
  final logsAsync = ref.watch(todayPrayerLogsProvider);
  return logsAsync.whenData(_homePrayerSummaryFromLogs);
});

final homePrayerHeroProvider =
    NotifierProvider<HomePrayerHeroNotifier, HomePrayerHeroState>(() {
  return HomePrayerHeroNotifier();
});

class HomePrayerHeroNotifier extends Notifier<HomePrayerHeroState> {
  bool _isFetchingLocation = false;

  @override
  HomePrayerHeroState build() {
    final logsAsync = ref.watch(todayPrayerLogsProvider);
    final summary = logsAsync.hasValue
        ? _homePrayerSummaryFromLogs(logsAsync.value ?? const [])
        : const HomePrayerSummary(completed: 0, total: 0, prayers: []);

    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    if (settingsAsync.hasError) {
      return HomePrayerHeroState(
        status: HomePrayerHeroStatus.error,
        summary: summary,
        locationError: settingsAsync.error.toString(),
      );
    }
    if (!settingsAsync.hasValue) {
      return HomePrayerHeroState(
        status: HomePrayerHeroStatus.loading,
        summary: summary,
      );
    }

    final settings = settingsAsync.value;
    if (settings == null || !settings.hasLocation) {
      _triggerBackgroundLocationFetch();
      return HomePrayerHeroState(
        status: HomePrayerHeroStatus.notConfigured,
        summary: summary,
      );
    }

    final today = AppDateUtils.dateOnly(DateTime.now());
    final timesAsync = ref.watch(prayerTimesProvider(today));

    if (timesAsync.hasError) {
      final error = timesAsync.error;
      final status = _isNetworkError(error)
          ? HomePrayerHeroStatus.noInternet
          : HomePrayerHeroStatus.error;
      return HomePrayerHeroState(
        status: status,
        summary: summary,
        locationError: error.toString(),
      );
    }
    if (!timesAsync.hasValue) {
      return HomePrayerHeroState(
        status: HomePrayerHeroStatus.loading,
        summary: summary,
      );
    }

    final times = timesAsync.value;
    if (times == null) {
      return HomePrayerHeroState(
        status: HomePrayerHeroStatus.error,
        summary: summary,
      );
    }

    return _calculateDynamicState(times, summary);
  }

  void forceLocationFetch() {
    _triggerBackgroundLocationFetch(force: true);
  }

  void _triggerBackgroundLocationFetch({bool force = false}) {
    if (_isFetchingLocation && !force) return;
    _isFetchingLocation = true;

    Future.microtask(() async {
      state = HomePrayerHeroState(
        status: HomePrayerHeroStatus.loading,
        summary: state.summary,
      );
      try {
        final locationService = PrayerLocationService();
        final result = await locationService.getCurrentPosition();

        final repository = ref.read(prayerSettingsRepositoryProvider);
        await repository.savePrayerLocation(
          latitude: result.position.latitude,
          longitude: result.position.longitude,
          locationLabel: result.locationName ?? 'Current Location',
        );
        _isFetchingLocation = false;
      } catch (e) {
        _isFetchingLocation = false;
        var status = HomePrayerHeroStatus.error;
        var errMsg = e.toString();

        if (e is PrayerLocationException) {
          switch (e.error) {
            case PrayerLocationError.locationServicesDisabled:
              status = HomePrayerHeroStatus.locationDisabled;
              errMsg = 'Location services are disabled. Please turn on your device GPS.';
              break;
            case PrayerLocationError.permissionDenied:
            case PrayerLocationError.permissionDeniedForever:
              status = HomePrayerHeroStatus.permissionDenied;
              errMsg = 'Location permission denied. Please grant permission in App Settings.';
              break;
            case PrayerLocationError.locationTimeout:
              status = HomePrayerHeroStatus.error;
              errMsg = 'Location request timed out. Please check your network and GPS.';
              break;
          }
        } else if (_isNetworkError(e)) {
          status = HomePrayerHeroStatus.noInternet;
          errMsg = 'Network request failed. Please check your internet connection.';
        }

        state = HomePrayerHeroState(
          status: status,
          summary: state.summary,
          locationError: errMsg,
        );
      }
    });
  }

  bool _isNetworkError(Object? error) {
    if (error == null) return false;
    final str = error.toString().toLowerCase();
    return str.contains('socketexception') ||
        str.contains('httpclientexception') ||
        str.contains('network') ||
        str.contains('handshake') ||
        str.contains('failed host lookup');
  }

  HomePrayerHeroState _calculateDynamicState(
    DailyPrayerTimes times,
    HomePrayerSummary summary,
  ) {
    final now = DateTime.now();
    final d = times.date;

    DateTime toDateTime(TimeOfDay tod, [DateTime? baseDate]) {
      final base = baseDate ?? d;
      return DateTime(base.year, base.month, base.day, tod.hour, tod.minute);
    }

    final fajrToday = toDateTime(times.fajr);
    final sunriseToday = toDateTime(times.sunrise);
    final dhuhrToday = toDateTime(times.dhuhr);
    final asrToday = toDateTime(times.asr);
    final maghribToday = toDateTime(times.maghrib);
    final ishaToday = toDateTime(times.isha);

    final sunriseForbiddenEnd = sunriseToday.add(const Duration(minutes: 15));
    final ishraqEnd = sunriseToday.add(const Duration(minutes: 45));
    final zawalStart = dhuhrToday.subtract(const Duration(minutes: 10));
    final sunsetForbiddenStart = maghribToday.subtract(const Duration(minutes: 15));

    String nextFardName = 'Fajr';
    DateTime nextFardTime = fajrToday;

    if (now.isBefore(fajrToday)) {
      nextFardName = 'Fajr';
      nextFardTime = fajrToday;
    } else if (now.isBefore(dhuhrToday)) {
      nextFardName = 'Dhuhr';
      nextFardTime = dhuhrToday;
    } else if (now.isBefore(asrToday)) {
      nextFardName = 'Asr';
      nextFardTime = asrToday;
    } else if (now.isBefore(maghribToday)) {
      nextFardName = 'Maghrib';
      nextFardTime = maghribToday;
    } else if (now.isBefore(ishaToday)) {
      nextFardName = 'Isha';
      nextFardTime = ishaToday;
    } else {
      nextFardName = 'Fajr';
      nextFardTime = fajrToday.add(const Duration(days: 1));
    }

    String currentName = 'Isha';
    String currentRange = '';

    if (now.isBefore(fajrToday)) {
      final ishaYesterday = ishaToday.subtract(const Duration(days: 1));
      final nightDuration = fajrToday.difference(ishaYesterday);
      final lastThirdStart = fajrToday.subtract(nightDuration ~/ 3);

      if (now.isAfter(lastThirdStart)) {
        currentName = 'Tahajjud (Best Time)';
      } else {
        currentName = 'Tahajjud / Night';
      }
      currentRange = '${_formatTimeOnly(ishaYesterday)} - ${_formatTimeOnly(fajrToday)}';
    } else if (now.isBefore(sunriseToday)) {
      currentName = 'Fajr';
      currentRange = '${_formatTimeOnly(fajrToday)} - ${_formatTimeOnly(sunriseToday)}';
    } else if (now.isBefore(sunriseForbiddenEnd)) {
      currentName = 'Forbidden Sunrise';
      currentRange = '${_formatTimeOnly(sunriseToday)} - ${_formatTimeOnly(sunriseForbiddenEnd)}';
    } else if (now.isBefore(ishraqEnd)) {
      currentName = 'Ishraq / Nafl';
      currentRange = '${_formatTimeOnly(sunriseForbiddenEnd)} - ${_formatTimeOnly(ishraqEnd)}';
    } else if (now.isBefore(zawalStart)) {
      currentName = 'Chasht / Duha';
      currentRange = '${_formatTimeOnly(ishraqEnd)} - ${_formatTimeOnly(zawalStart)}';
    } else if (now.isBefore(dhuhrToday)) {
      currentName = 'Forbidden Zawal';
      currentRange = '${_formatTimeOnly(zawalStart)} - ${_formatTimeOnly(dhuhrToday)}';
    } else if (now.isBefore(asrToday)) {
      currentName = 'Dhuhr';
      currentRange = '${_formatTimeOnly(dhuhrToday)} - ${_formatTimeOnly(asrToday)}';
    } else if (now.isBefore(sunsetForbiddenStart)) {
      currentName = 'Asr';
      currentRange = '${_formatTimeOnly(asrToday)} - ${_formatTimeOnly(sunsetForbiddenStart)}';
    } else if (now.isBefore(maghribToday)) {
      currentName = 'Forbidden Sunset';
      currentRange = '${_formatTimeOnly(sunsetForbiddenStart)} - ${_formatTimeOnly(maghribToday)}';
    } else if (now.isBefore(ishaToday)) {
      currentName = 'Maghrib';
      currentRange = '${_formatTimeOnly(maghribToday)} - ${_formatTimeOnly(ishaToday)}';
    } else {
      final fajrTomorrow = fajrToday.add(const Duration(days: 1));
      final nightDuration = fajrTomorrow.difference(ishaToday);
      final lastThirdStart = fajrTomorrow.subtract(nightDuration ~/ 3);

      if (now.isAfter(lastThirdStart)) {
        currentName = 'Tahajjud (Best Time)';
      } else {
        currentName = 'Isha';
      }
      currentRange = '${_formatTimeOnly(ishaToday)} - ${_formatTimeOnly(fajrTomorrow)}';
    }

    return HomePrayerHeroState(
      status: HomePrayerHeroStatus.ready,
      summary: summary,
      nextPrayerName: nextFardName,
      nextPrayerTime: nextFardTime,
      currentPrayerName: currentName,
      currentPrayerRange: currentRange,
      times: times,
    );
  }

  String _formatTimeOnly(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$min $ampm';
  }
}


HomePrayerSummary _homePrayerSummaryFromLogs(List<PrayerLog> logs) {
  final sorted = sortPrayerLogs(logs);
  final completed = sorted.where(isPrayerCompleted).length;
  final prayers = sorted.map((log) {
    final status = displayStatusForLog(log);
    return HomePrayerItem(
      name: log.isJumuah ? 'jumuah' : log.prayerName,
      status: status.value,
      isJumuah: log.isJumuah,
    );
  }).toList();
  return HomePrayerSummary(
    completed: completed,
    total: sorted.length,
    prayers: prayers,
  );
}



// ─── Amal summary ─────────────────────────────────────────────────────────────

final homeAmalSummaryProvider = Provider<AsyncValue<HomeAmalSummary>>((ref) {
  final itemsAsync = ref.watch(todayAmalItemsProvider);
  final logsAsync = ref.watch(todayAmalLogsProvider);
  final categoriesAsync = ref.watch(dailyAmalCategoriesProvider);

  return itemsAsync.whenData((items) {
    final logs = logsAsync.asData?.value ?? <DailyAmalLog>[];
    final categories = categoriesAsync.asData?.value ?? <TrackerCategory>[];
    final logMap = {for (final l in logs) l.trackerItemId: l};
    final categoryMap = {for (final c in categories) c.id: c.name};

    var completed = 0;
    var partial = 0;
    final pendingItems = <HomeAmalItem>[];
    final partialItems = <HomeAmalItem>[];

    for (final item in items) {
      final log = logMap[item.id];
      final categoryName = categoryMap[item.categoryId];
      final isCompleted = log?.isCompleted ?? false;
      final completedValue = log?.completedValue ?? 0.0;
      final isPartial = !isCompleted && completedValue > 0;

      if (isCompleted) {
        completed++;
      } else if (isPartial) {
        partial++;
        partialItems.add(
          HomeAmalItem(
            name: item.title,
            isDone: false,
            isPartial: true,
            categoryName: categoryName,
          ),
        );
      } else {
        pendingItems.add(
          HomeAmalItem(
            name: item.title,
            isDone: false,
            categoryName: categoryName,
          ),
        );
      }
    }

    // Show up to 3 pending items; fill remaining slot with 1 partial if space.
    final showPending = pendingItems.take(3).toList();
    final extraPendingCount = pendingItems.length > 3
        ? pendingItems.length - 3
        : 0;
    final topItems = <HomeAmalItem>[
      ...showPending,
      if (showPending.length < 3 && partialItems.isNotEmpty) partialItems.first,
    ];

    return HomeAmalSummary(
      completed: completed,
      partial: partial,
      total: items.length,
      topItems: topItems,
      extraPendingCount: extraPendingCount,
    );
  });
});

// ─── Dhikr summary ────────────────────────────────────────────────────────────

final homeDhikrSummaryProvider = Provider<AsyncValue<HomeDhikrSummary>>((ref) {
  final itemsAsync = ref.watch(todayDhikrItemsProvider);
  final logsAsync = ref.watch(todayDhikrLogsProvider);

  return itemsAsync.whenData((items) {
    final logs = logsAsync.asData?.value ?? <DhikrLog>[];
    final logMap = {for (final l in logs) l.trackerItemId: l};

    final totalCompleted = logs.fold<int>(0, (s, l) => s + l.completedCount);
    final totalTarget = items.fold<int>(
      0,
      (s, item) => s + dhikrTargetFor(item, logMap[item.id]),
    );

    // Build per-item UI model and tally completed items in one pass.
    var completedItems = 0;
    final allDhikrItems = <HomeDhikrItem>[];
    for (final item in items) {
      final log = logMap[item.id];
      final target = dhikrTargetFor(item, log);
      final done = log?.completedCount ?? 0;
      final isCompleted = target > 0 && done >= target;
      if (isCompleted) completedItems++;
      allDhikrItems.add(
        HomeDhikrItem(
          name: item.title,
          completedCount: done,
          targetCount: target,
          isCompleted: isCompleted,
        ),
      );
    }

    // Active = started (done > 0) but not finished.
    final activeItems = allDhikrItems
        .where((i) => i.completedCount > 0 && !i.isCompleted)
        .toList();

    final List<HomeDhikrItem> topActiveItems;
    if (activeItems.isNotEmpty) {
      topActiveItems = activeItems.take(2).toList();
    } else if (completedItems == items.length && items.isNotEmpty) {
      // All done — card will show success state.
      topActiveItems = [];
    } else {
      // Nothing started yet — show 2 items with lowest completion ratio.
      final notDone = allDhikrItems.where((i) => !i.isCompleted).toList()
        ..sort((a, b) => a.progress.compareTo(b.progress));
      topActiveItems = notDone.take(2).toList();
    }

    return HomeDhikrSummary(
      completedCount: totalCompleted,
      totalCount: totalTarget,
      completedItems: completedItems,
      totalItems: items.length,
      topActiveItems: topActiveItems,
    );
  });
});

// ─── Overall progress ─────────────────────────────────────────────────────────

final homeOverallProgressProvider = Provider<double>((ref) {
  final prayer = ref.watch(homePrayerSummaryProvider);
  final amal = ref.watch(homeAmalSummaryProvider);
  final dhikr = ref.watch(homeDhikrSummaryProvider);

  final progresses = <double>[];

  prayer.whenData((p) {
    if (p.total > 0) progresses.add(p.progress);
  });
  amal.whenData((a) {
    if (a.total > 0) progresses.add(a.progress);
  });
  dhikr.whenData((d) {
    if (d.totalCount > 0) progresses.add(d.progress);
  });

  if (progresses.isEmpty) return 0.0;
  return progresses.fold(0.0, (a, b) => a + b) / progresses.length;
});

// ─── Combined target count (prayer + amal) for progress display ───────────────

/// Returns (completed, total) across prayers and amal items.
(int completed, int total) homeTargetCountsFrom(
  AsyncValue<HomePrayerSummary> prayer,
  AsyncValue<HomeAmalSummary> amal,
) {
  int completed = 0;
  int total = 0;
  prayer.whenData((p) {
    completed += p.completed;
    total += p.total;
  });
  amal.whenData((a) {
    completed += a.completed;
    total += a.total;
  });
  return (completed, total);
}

// ─── Aggregated Home view model ───────────────────────────────────────────────

/// Combines Prayer, Amal, Dhikr, streak, date and insight into one
/// [AsyncValue<HomeViewModel>] so widgets can watch a single provider.
final homeViewModelProvider = Provider<AsyncValue<HomeViewModel>>((ref) {
  final prayerAsync = ref.watch(homePrayerSummaryProvider);
  final amalAsync = ref.watch(homeAmalSummaryProvider);
  final dhikrAsync = ref.watch(homeDhikrSummaryProvider);
  final streakAsync = ref.watch(homeStreakProvider);
  final dateData = ref.watch(homeDateProvider);
  final insightIndex = ref.watch(homeInsightProvider);
  final locale = ref.watch(localeControllerProvider);
  final effectiveLocale = locale ?? PlatformDispatcher.instance.locale;
  final l10n = lookupAppLocalizations(
    AppLocalizations.supportedLocales.any(
          (supported) => supported.languageCode == effectiveLocale.languageCode,
        )
        ? effectiveLocale
        : const Locale('en'),
  );

  if (prayerAsync.isLoading || amalAsync.isLoading || dhikrAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (prayerAsync.hasError) {
    return AsyncValue.error(prayerAsync.error!, prayerAsync.stackTrace!);
  }
  if (amalAsync.hasError) {
    return AsyncValue.error(amalAsync.error!, amalAsync.stackTrace!);
  }
  if (dhikrAsync.hasError) {
    return AsyncValue.error(dhikrAsync.error!, dhikrAsync.stackTrace!);
  }

  final prayer = prayerAsync.requireValue;
  final amal = amalAsync.requireValue;
  final dhikr = dhikrAsync.requireValue;
  final streak = streakAsync.asData?.value ?? 0;

  final progresses = <double>[];
  if (prayer.total > 0) progresses.add(prayer.progress);
  if (amal.total > 0) progresses.add(amal.progress);
  if (dhikr.totalCount > 0) progresses.add(dhikr.progress);
  final overallProgress = progresses.isEmpty
      ? 0.0
      : progresses.fold(0.0, (s, x) => s + x) / progresses.length;

  return AsyncValue.data(
    HomeViewModel(
      dateData: dateData,
      insightText: homeInsightText(l10n, insightIndex),
      currentStreak: streak,
      overallProgress: overallProgress,
      completedTargets: prayer.completed + amal.completed,
      totalTargets: prayer.total + amal.total,
      prayerSummary: prayer,
      amalSummary: amal,
      dhikrSummary: dhikr,
      readingCount: 0,
      reflectionCount: 0,
    ),
  );
});

// ─── Streak (consecutive active days) ────────────────────────────────────────

/// Returns the current streak count (consecutive days with any activity).
/// Uses the calendar stats snapshot to avoid heavy computation.
/// Falls back to 0 while loading or on error.
final homeStreakProvider = FutureProvider<int>((ref) async {
  await ref.watch(statsSnapshotBackfillProvider.future);
  final repo = ref.watch(calendarStatsRepositoryProvider);
  final today = AppDateUtils.dateOnly(DateTime.now());
  final start = today.subtract(const Duration(days: 60));
  final days = await repo.loadRange(start, today);
  var streak = 0;
  for (final day in days.reversed) {
    if (!day.hasAnyActivity) break;
    streak++;
  }
  return streak;
});
