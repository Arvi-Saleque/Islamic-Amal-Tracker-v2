import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';

import '../../../../core/localization/locale_controller.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/data/prayer_elapsed_sync_provider.dart';
import '../../../prayer/data/prayer_time_cache.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../../../prayer/data/prayer_settings_saver.dart';
import '../../../prayer/presentation/widgets/prayer_helpers.dart';
import '../../../prayer/domain/prayer_window_resolver.dart';
import '../../../tracker/presentation/dhikr/widgets/dhikr_helpers.dart';
import '../../../stats/data/stats_repository_provider.dart';
import '../../presentation/providers/today_dashboard_providers.dart';
import '../models/home_dashboard_data.dart';
import '../../../../core/utils/app_time_formatter.dart';
import 'home_date_provider.dart';

import '../../../prayer/data/prayer_location_service.dart';
import '../../../../core/database/database_enums.dart';
import '../../../tracker/presentation/daily_amal/providers/amal_daily_progress_provider.dart';
import '../../../tracker/presentation/dhikr/providers/dhikr_daily_progress_provider.dart';
import '../../../prayer/data/prayer_repository.dart';

// ─── Prayer summary ───────────────────────────────────────────────────────────

final prayerSummaryForDateProvider =
    Provider.family<AsyncValue<HomePrayerSummary>, DateTime>((ref, date) {
      final syncAsync = ref.watch(prayerElapsedPendingSyncProvider(date));
      if (syncAsync.isLoading) {
        return const AsyncValue.loading();
      }
      if (syncAsync.hasError) {
        return AsyncValue.error(syncAsync.error!, syncAsync.stackTrace!);
      }

      final logsAsync = ref.watch(
        StreamProvider<List<PrayerLog>>((ref) {
          return ref
              .watch(prayerRepositoryProvider)
              .watchPrayerLogsForDate(date);
        }),
      );
      return logsAsync.whenData(_homePrayerSummaryFromLogs);
    });

final homePrayerSummaryProvider = Provider<AsyncValue<HomePrayerSummary>>((
  ref,
) {
  final today = ref.watch(todayDateProvider);
  return ref.watch(prayerSummaryForDateProvider(today));
});

final hasAnyCachedTimesProvider = FutureProvider<bool>((ref) {
  final cache = ref.watch(prayerTimeCacheRepositoryProvider);
  return cache.hasAnyCachedTimes();
});

final homePrayerHeroProvider =
    NotifierProvider<HomePrayerHeroNotifier, HomePrayerHeroState>(() {
      return HomePrayerHeroNotifier();
    });

class HomePrayerHeroNotifier extends Notifier<HomePrayerHeroState> {
  bool _isFetchingLocation = false;
  bool _isOffline = false;
  bool _isCheckingOffline = false;
  bool _isPrefetching = false;

  @override
  HomePrayerHeroState build() {
    final now = ref.watch(minuteTickerProvider);
    final locale = ref.watch(localeControllerProvider);
    final localeCode = locale?.languageCode;

    final logsAsync = ref.watch(todayPrayerLogsProvider);
    final summary = logsAsync.hasValue
        ? _homePrayerSummaryFromLogs(logsAsync.value ?? const [])
        : const HomePrayerSummary(completed: 0, total: 0, prayers: []);

    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    if (settingsAsync.hasError) {
      return HomePrayerHeroState(
        status: HomePrayerHeroStatus.error,
        summary: summary,
        errorType: HomePrayerHeroError.unknown,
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
      return HomePrayerHeroState(
        status: HomePrayerHeroStatus.notConfigured,
        summary: summary,
      );
    }

    final hasAnyCacheAsync = ref.watch(hasAnyCachedTimesProvider);

    final today = ref.watch(todayDateProvider);
    final timesAsync = ref.watch(prayerTimesProvider(today));

    if (timesAsync.hasError) {
      final error = timesAsync.error;
      final status = _isNetworkError(error)
          ? HomePrayerHeroStatus.noInternet
          : HomePrayerHeroStatus.error;
      final HomePrayerHeroError errorType;
      if (_isNetworkError(error)) {
        final hasAnyCached = hasAnyCacheAsync.value ?? false;
        errorType = hasAnyCached
            ? HomePrayerHeroError.settingsChangeRequired
            : HomePrayerHeroError.networkError;
      } else {
        errorType = HomePrayerHeroError.unknown;
      }
      return HomePrayerHeroState(
        status: status,
        summary: summary,
        errorType: errorType,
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
        errorType: HomePrayerHeroError.unknown,
      );
    }

    final tomorrow = today.add(const Duration(days: 1));
    final tomorrowTimesAsync = ref.watch(prayerTimesProvider(tomorrow));

    // Determine if we strictly need tomorrow's times (after Isha)
    final ishaDateTime = DateTime(
      today.year,
      today.month,
      today.day,
      times.times.isha.hour,
      times.times.isha.minute,
    );
    final needsTomorrow =
        now.isAfter(ishaDateTime) || now.isAtSameMomentAs(ishaDateTime);

    if (needsTomorrow) {
      if (tomorrowTimesAsync.isLoading) {
        return HomePrayerHeroState(
          status: HomePrayerHeroStatus.loading,
          summary: summary,
        );
      }
      if (tomorrowTimesAsync.hasError) {
        final error = tomorrowTimesAsync.error;
        final status = _isNetworkError(error)
            ? HomePrayerHeroStatus.noInternet
            : HomePrayerHeroStatus.error;
        return HomePrayerHeroState(
          status: status,
          summary: summary,
          errorType: _isNetworkError(error)
              ? HomePrayerHeroError.networkError
              : HomePrayerHeroError.unknown,
        );
      }
      if (!tomorrowTimesAsync.hasValue || tomorrowTimesAsync.value == null) {
        return HomePrayerHeroState(
          status: HomePrayerHeroStatus.error,
          summary: summary,
          errorType: HomePrayerHeroError.unknown,
        );
      }
    }

    return _calculateDynamicState(
      times.times,
      tomorrowTimesAsync.value?.times,
      summary,
      now,
      localeCode,
    );
  }

  void forceLocationFetch() {
    _triggerBackgroundLocationFetch(force: true);
  }

  void refreshPrayerTimesOnly() {
    final today = ref.read(todayDateProvider);
    ref.invalidate(prayerTimesProvider(today));
    ref.invalidate(prayerTimesProvider(today.add(const Duration(days: 1))));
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

        final saver = ref.read(prayerSettingsSaverProvider);
        await saver.saveLocation(
          latitude: result.position.latitude,
          longitude: result.position.longitude,
          locationLabel: result.locationName ?? '',
        );
        _isFetchingLocation = false;
      } catch (e) {
        _isFetchingLocation = false;
        var status = HomePrayerHeroStatus.error;
        HomePrayerHeroError? errorType = HomePrayerHeroError.unknown;

        if (e is PrayerLocationException) {
          switch (e.error) {
            case PrayerLocationError.locationServicesDisabled:
              status = HomePrayerHeroStatus.locationDisabled;
              errorType = null;
              break;
            case PrayerLocationError.permissionDenied:
            case PrayerLocationError.permissionDeniedForever:
              status = HomePrayerHeroStatus.permissionDenied;
              errorType = HomePrayerHeroError.unknown;
              break;
            case PrayerLocationError.locationTimeout:
              status = HomePrayerHeroStatus.error;
              errorType = HomePrayerHeroError.locationTimeout;
              break;
          }
        } else if (_isNetworkError(e)) {
          status = HomePrayerHeroStatus.noInternet;
          errorType = HomePrayerHeroError.networkError;
        }

        state = HomePrayerHeroState(
          status: status,
          summary: state.summary,
          errorType: errorType,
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

  Future<bool> _checkIsOffline() async {
    try {
      final result = await InternetAddress.lookup(
        'api.aladhan.com',
      ).timeout(const Duration(seconds: 2));
      return result.isEmpty || result.first.address.isEmpty;
    } catch (_) {
      return true;
    }
  }

  void _checkOfflineState() {
    if (_isCheckingOffline) return;
    _isCheckingOffline = true;

    Future.microtask(() async {
      try {
        final offline = await _checkIsOffline();
        if (offline != _isOffline) {
          _isOffline = offline;
          state = HomePrayerHeroState(
            status: state.status,
            summary: state.summary,
            nextWindowType: state.nextWindowType,
            nextPrayerTime: state.nextPrayerTime,
            currentWindowType: state.currentWindowType,
            currentPrayerRange: state.currentPrayerRange,
            currentWindowStart: state.currentWindowStart,
            currentWindowEnd: state.currentWindowEnd,
            currentWindowProgress: state.currentWindowProgress,
            times: state.times,
            errorType: state.errorType,
            isOfflineCache: _isOffline && state.times != null,
          );
        }
      } catch (_) {
        // Ignore
      } finally {
        _isCheckingOffline = false;
      }
    });
  }

  void _checkRollingPrefetch(PrayerTimeSettings settings) {
    if (_isPrefetching) return;
    _isPrefetching = true;

    Future.microtask(() async {
      try {
        final offline = await _checkIsOffline();
        if (offline) {
          _isPrefetching = false;
          return;
        }

        final cache = ref.read(prayerTimeCacheRepositoryProvider);
        final today = ref.read(todayDateProvider);

        final count = await cache.getFutureCachedDaysCount(
          fromDate: today.add(const Duration(days: 1)),
          settings: settings,
        );

        if (count < 15) {
          await _performRollingPrefetch(settings, today);
        }
      } catch (_) {
        // Ignore
      } finally {
        _isPrefetching = false;
      }
    });
  }

  Future<void> _performRollingPrefetch(
    PrayerTimeSettings settings,
    DateTime baseDate,
  ) async {
    final service = ref.read(prayerTimeServiceProvider);
    final cache = ref.read(prayerTimeCacheRepositoryProvider);

    final monthsToFetch = <(int year, int month)>[];
    for (int i = 0; i < 6; i++) {
      final targetYear = baseDate.year + (baseDate.month + i - 1) ~/ 12;
      final targetMonth = (baseDate.month + i - 1) % 12 + 1;
      final pair = (targetYear, targetMonth);
      if (!monthsToFetch.contains(pair)) {
        monthsToFetch.add(pair);
      }
    }

    final allFetchedTimes = <DailyPrayerTimes>[];
    for (final (year, month) in monthsToFetch) {
      try {
        final monthTimes = await service.fetchMonthPrayerTimes(
          year: year,
          month: month,
          settings: settings,
        );
        allFetchedTimes.addAll(monthTimes);
      } catch (_) {
        // Graceful error handling per month
      }
    }

    if (allFetchedTimes.isNotEmpty) {
      await cache.savePrayerTimes(allFetchedTimes, settings);
    }
  }

  HomePrayerHeroState _calculateDynamicState(
    DailyPrayerTimes times,
    DailyPrayerTimes? tomorrowTimes,
    HomePrayerSummary summary,
    DateTime now,
    String? localeCode,
  ) {
    const resolver = PrayerWindowResolver();

    final currentWindow = resolver.resolveCurrentWindow(
      times,
      now,
      tomorrowTimes,
    );
    final nextFardWindow = resolver.resolveNextFard(times, now, tomorrowTimes);

    _checkOfflineState();
    final settingsAsync = ref.read(prayerTimeSettingsProvider);
    if (settingsAsync.hasValue && settingsAsync.value != null) {
      _checkRollingPrefetch(settingsAsync.value!);
    }

    double? currentWindowProgress;
    if (currentWindow != null) {
      final totalSeconds = currentWindow.endTime
          .difference(currentWindow.startTime)
          .inSeconds;
      if (totalSeconds > 0) {
        final elapsedSeconds = now
            .difference(currentWindow.startTime)
            .inSeconds;
        currentWindowProgress = (elapsedSeconds / totalSeconds).clamp(0.0, 1.0);
      } else {
        currentWindowProgress = 0.0;
      }
    }

    return HomePrayerHeroState(
      status: HomePrayerHeroStatus.ready,
      summary: summary,
      nextWindowType: nextFardWindow?.type,
      nextPrayerTime: nextFardWindow?.startTime,
      currentWindowType: currentWindow?.type,
      currentPrayerRange: currentWindow == null
          ? null
          : AppTimeFormatter.formatRange(
              currentWindow.startTime,
              currentWindow.endTime,
              localeCode,
            ),
      currentWindowStart: currentWindow?.startTime,
      currentWindowEnd: currentWindow?.endTime,
      currentWindowProgress: currentWindowProgress,
      times: times,
      isOfflineCache: _isOffline,
    );
  }
}

HomePrayerType? _mapToHomePrayerType(String name) {
  switch (name.toLowerCase()) {
    case 'fajr':
      return HomePrayerType.fajr;
    case 'dhuhr':
      return HomePrayerType.dhuhr;
    case 'asr':
      return HomePrayerType.asr;
    case 'maghrib':
      return HomePrayerType.maghrib;
    case 'isha':
      return HomePrayerType.isha;
    default:
      return null;
  }
}

HomePrayerSummary _homePrayerSummaryFromLogs(List<PrayerLog> logs) {
  final sorted = sortPrayerLogs(logs);
  final prayers = <HomePrayerItem>[];
  var completed = 0;

  for (final log in sorted) {
    final type = log.isJumuah
        ? HomePrayerType.jumuah
        : _mapToHomePrayerType(log.prayerName);
    if (type == null) {
      continue;
    }
    final status = displayStatusForLog(log);
    if (isPrayerCompleted(log)) {
      completed++;
    }
    prayers.add(
      HomePrayerItem(
        type: type,
        status: status,
        isJumuah: log.isJumuah,
        completedAt: log.completedAt ?? log.loggedAt,
      ),
    );
  }

  return HomePrayerSummary(
    completed: completed,
    total: prayers.length,
    prayers: prayers,
  );
}

// ─── Amal summary ─────────────────────────────────────────────────────────────

final homeAmalSummaryProvider = Provider<AsyncValue<HomeAmalSummary>>((ref) {
  final today = ref.watch(todayDateProvider);
  final progressAsync = ref.watch(amalDailyProgressProvider(today));
  final categoriesAsync = ref.watch(dailyAmalCategoriesProvider);

  if (progressAsync.isLoading) return const AsyncValue.loading();
  if (progressAsync.hasError)
    return AsyncValue.error(progressAsync.error!, progressAsync.stackTrace!);

  return progressAsync.whenData((progress) {
    final items = progress.items;
    final logMap = progress.logsByItemId;
    final categories = categoriesAsync.asData?.value ?? <TrackerCategory>[];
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
            id: item.id,
            trackerType: TrackerType.values.firstWhere(
              (t) => t.value == item.trackerType,
              orElse: () => TrackerType.boolean,
            ),
            routineSlot: RoutineSlot.fromValue(item.routineSlot),
            categoryId: item.categoryId,
            name: item.title,
            isDone: false,
            isPartial: true,
            categoryName: categoryName,
          ),
        );
      } else {
        pendingItems.add(
          HomeAmalItem(
            id: item.id,
            trackerType: TrackerType.values.firstWhere(
              (t) => t.value == item.trackerType,
              orElse: () => TrackerType.boolean,
            ),
            routineSlot: RoutineSlot.fromValue(item.routineSlot),
            categoryId: item.categoryId,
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

    final allPendingItems = <HomeAmalItem>[...pendingItems, ...partialItems];

    return HomeAmalSummary(
      completed: completed,
      partial: partial,
      total: items.length,
      topItems: topItems,
      allPendingItems: allPendingItems,
      extraPendingCount: extraPendingCount,
    );
  });
});

// ─── Dhikr summary ────────────────────────────────────────────────────────────

final homeDhikrSummaryProvider = Provider<AsyncValue<HomeDhikrSummary>>((ref) {
  final today = ref.watch(todayDateProvider);
  final progressAsync = ref.watch(dhikrDailyProgressProvider(today));

  if (progressAsync.isLoading) return const AsyncValue.loading();
  if (progressAsync.hasError)
    return AsyncValue.error(progressAsync.error!, progressAsync.stackTrace!);

  return progressAsync.whenData((progress) {
    final items = progress.items;
    final logMap = progress.logsByItemId;

    final totalCompleted = progress.completedCount;
    final totalTarget = progress.totalCount;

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
          id: item.id,
          trackerType: TrackerType.values.firstWhere(
            (t) => t.value == item.trackerType,
            orElse: () => TrackerType.counter,
          ),
          routineSlot: RoutineSlot.fromValue(item.routineSlot),
          categoryId: item.categoryId,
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

    final allPendingItems = allDhikrItems.where((i) => !i.isCompleted).toList();

    return HomeDhikrSummary(
      completedCount: totalCompleted,
      totalCount: totalTarget,
      completedItems: completedItems,
      totalItems: items.length,
      topActiveItems: topActiveItems,
      allPendingItems: allPendingItems,
    );
  });
});

// ─── Overall progress ─────────────────────────────────────────────────────────

final homeDailyProgressProvider =
    Provider.family<AsyncValue<double?>, DateTime>((ref, date) {
      final prayer = ref.watch(prayerSummaryForDateProvider(date));
      final amal = ref.watch(amalDailyProgressProvider(date));
      final dhikr = ref.watch(dhikrDailyProgressProvider(date));

      if (prayer.isLoading || amal.isLoading || dhikr.isLoading) {
        return const AsyncValue.loading();
      }
      if (prayer.hasError || amal.hasError || dhikr.hasError) {
        return AsyncValue.error('Failed to load progress', StackTrace.current);
      }

      final progresses = <double>[];
      if (prayer.hasValue && prayer.requireValue.total > 0) {
        progresses.add(prayer.requireValue.progress);
      }
      if (amal.hasValue && amal.requireValue.total > 0) {
        progresses.add(amal.requireValue.progress);
      }
      if (dhikr.hasValue && dhikr.requireValue.totalCount > 0) {
        progresses.add(dhikr.requireValue.progress);
      }

      if (progresses.isEmpty) return const AsyncValue.data(null);
      final avg = progresses.fold(0.0, (x, y) => x + y) / progresses.length;
      return AsyncValue.data(avg);
    });

final homeOverallProgressProvider = Provider<AsyncValue<double>>((ref) {
  final today = ref.watch(todayDateProvider);
  final progress = ref.watch(homeDailyProgressProvider(today));
  return progress.whenData((v) => v ?? 0.0);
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

// ─── Streak (consecutive active days) ────────────────────────────────────────

/// Returns the current streak count (consecutive days with any activity).
/// Uses the calendar stats snapshot to avoid heavy computation.
/// Falls back to 0 while loading or on error.
final homeStreakProvider = FutureProvider<int>((ref) async {
  await ref.watch(statsSnapshotBackfillProvider.future);
  final repo = ref.watch(calendarStatsRepositoryProvider);
  final today = ref.watch(todayDateProvider);
  final start = today.subtract(const Duration(days: 60));
  final days = await repo.loadRange(start, today);
  var streak = 0;
  for (final day in days.reversed) {
    if (!day.hasAnyActivity) break;
    streak++;
  }
  return streak;
});

final yesterdayProgressProvider = Provider<AsyncValue<double?>>((ref) {
  final today = ref.watch(todayDateProvider);
  final yesterday = AppDateUtils.dateOnly(
    today.subtract(const Duration(days: 1)),
  );
  return ref.watch(homeDailyProgressProvider(yesterday));
});
