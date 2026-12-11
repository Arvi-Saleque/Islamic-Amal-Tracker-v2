import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';

import '../../../../core/localization/locale_controller.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/data/prayer_elapsed_sync_provider.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../../../prayer/data/prayer_time_zone.dart';
import '../../../prayer/data/prayer_settings_saver.dart';
import '../../../prayer/presentation/widgets/prayer_helpers.dart';
import '../../../prayer/domain/prayer_window_resolver.dart';
import '../../../tracker/presentation/dhikr/widgets/dhikr_helpers.dart';
import '../../../stats/data/stats_models.dart';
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
import '../../../prayer/data/notifications/prayer_notification_scheduler.dart';
import '../../../reminders/data/reminder_repository.dart';

// ─── Prayer summary ───────────────────────────────────────────────────────────

final prayerLogsForDateProvider =
    StreamProvider.family<List<PrayerLog>, DateTime>((ref, rawDate) {
      final date = AppDateUtils.dateOnly(rawDate);
      return ref.watch(prayerRepositoryProvider).watchPrayerLogsForDate(date);
    });

final prayerSummaryForDateProvider =
    Provider.family<AsyncValue<HomePrayerSummary>, DateTime>((ref, date) {
      final syncAsync = ref.watch(prayerElapsedPendingSyncProvider(date));
      if (syncAsync.isLoading) {
        return const AsyncValue.loading();
      }
      if (syncAsync.hasError) {
        return AsyncValue.error(syncAsync.error!, syncAsync.stackTrace!);
      }

      final logsAsync = ref.watch(prayerLogsForDateProvider(date));
      return logsAsync.whenData(_homePrayerSummaryFromLogs);
    });

final homePrayerSummaryProvider = Provider<AsyncValue<HomePrayerSummary>>((
  ref,
) {
  final today = ref.watch(todayDateProvider);
  return ref.watch(prayerSummaryForDateProvider(today));
});

final homePrayerHeroProvider =
    NotifierProvider<HomePrayerHeroNotifier, HomePrayerHeroState>(() {
      return HomePrayerHeroNotifier();
    });

class HomePrayerHeroNotifier extends Notifier<HomePrayerHeroState> {
  bool _isFetchingLocation = false;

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

    final today = ref.watch(todayDateProvider);
    final timesAsync = ref.watch(prayerTimesProvider(today));

    // Prayer times are calculated on the device, so an error here can only
    // mean unusable settings — never a network problem.
    if (timesAsync.hasError) {
      return HomePrayerHeroState(
        status: HomePrayerHeroStatus.error,
        summary: summary,
        errorType: HomePrayerHeroError.unknown,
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
    // Last night's Islamic midnight starts the early-morning night window.
    final yesterdayTimesAsync = ref.watch(
      prayerTimesProvider(DateTime(today.year, today.month, today.day - 1)),
    );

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
        return HomePrayerHeroState(
          status: HomePrayerHeroStatus.error,
          summary: summary,
          errorType: HomePrayerHeroError.unknown,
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
      yesterdayTimesAsync.value?.times,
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
          timezone: await currentDeviceTimeZone(),
        );
        _isFetchingLocation = false;

        // The location changed, so today's reminders must move too. The
        // normal window refresh runs only once a day, hence `force`.
        await _rescheduleRemindersForNewLocation();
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

  Future<void> _rescheduleRemindersForNewLocation() async {
    final outcome = await runPrayerWindowReschedule(() async {
      final settings = await ref
          .read(prayerSettingsRepositoryProvider)
          .getPrayerTimeSettings();
      final rules = await ref
          .read(reminderRepositoryProvider)
          .getPrayerRelativeRules();
      return ref
          .read(prayerNotificationSchedulerProvider)
          .scheduleIfNeeded(
            settings: settings,
            prayerRelativeRules: rules,
            force: true,
          );
    });
    if (outcome.hasPartialFailure) {
      debugPrint(
        'Prayer reminders could not be fully rescheduled after a home '
        'location refresh: ${outcome.error}',
      );
    }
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
    DailyPrayerTimes? tomorrowTimes,
    DailyPrayerTimes? yesterdayTimes,
    HomePrayerSummary summary,
    DateTime now,
    String? localeCode,
  ) {
    const resolver = PrayerWindowResolver();

    final currentWindow = resolver.resolveCurrentWindow(
      times,
      now,
      tomorrowTimes,
      yesterdayTimes,
    );
    final nextFardWindow = resolver.resolveNextFard(times, now, tomorrowTimes);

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

    if (currentWindow == null || nextFardWindow == null) {
      return HomePrayerHeroState(
        status: HomePrayerHeroStatus.unavailable,
        summary: summary,
        errorType: HomePrayerHeroError.unknown,
      );
    }

    return HomePrayerHeroState(
      status: HomePrayerHeroStatus.ready,
      summary: summary,
      nextWindowType: nextFardWindow.type,
      nextPrayerTime: nextFardWindow.startTime,
      currentWindowType: currentWindow.type,
      currentPrayerRange: AppTimeFormatter.formatRange(
        currentWindow.startTime,
        currentWindow.shownEnd,
        localeCode,
      ),
      currentWindowStart: currentWindow.startTime,
      currentWindowEnd: currentWindow.endTime,
      currentWindowProgress: currentWindowProgress,
      times: times,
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
  if (progressAsync.hasError) {
    return AsyncValue.error(progressAsync.error!, progressAsync.stackTrace!);
  }

  return progressAsync.whenData((progress) {
    final items = progress.items;
    final logMap = progress.logsByItemId;
    final categories = categoriesAsync.asData?.value ?? <TrackerCategory>[];
    final categoryMap = {for (final c in categories) c.id: c.name};

    final completed = progress.completed;
    var partial = 0;
    final pendingItems = <HomeAmalItem>[];
    final partialItems = <HomeAmalItem>[];

    for (final item in items) {
      final log = logMap[item.id];
      final isCompleted = log?.isCompleted ?? false;
      if (isCompleted) continue; // skip completed

      final categoryName = categoryMap[item.categoryId];
      final completedValue = log?.completedValue ?? 0.0;
      final isPartial = completedValue > 0;

      if (isPartial) {
        partial++;
        partialItems.add(
          HomeAmalItem(
            id: item.id,
            trackerType: TrackerType.values.firstWhere(
              (t) => t.value == item.trackerType,
              orElse: () => TrackerType.boolean,
            ),
            routineSlot: RoutineSlot.firstFromValue(item.routineSlot),
            routineSlots: RoutineSlot.listFromValue(item.routineSlot),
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
            routineSlot: RoutineSlot.firstFromValue(item.routineSlot),
            routineSlots: RoutineSlot.listFromValue(item.routineSlot),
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
      total: progress.total,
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
  if (progressAsync.hasError) {
    return AsyncValue.error(progressAsync.error!, progressAsync.stackTrace!);
  }

  return progressAsync.whenData((progress) {
    final items = progress.items;
    final logMap = progress.logsByItemId;

    final totalCompleted = progress.creditedCompletedCount;
    final totalTarget = progress.totalTarget;
    final completedItems = progress.completedItems;

    // Build per-item UI model
    final allDhikrItems = <HomeDhikrItem>[];
    for (final item in items) {
      final log = logMap[item.id];
      final target = dhikrTargetFor(item, log);
      final done = log?.completedCount ?? 0;
      final isCompleted = target > 0 && done >= target;

      allDhikrItems.add(
        HomeDhikrItem(
          id: item.id,
          trackerType: TrackerType.values.firstWhere(
            (t) => t.value == item.trackerType,
            orElse: () => TrackerType.counter,
          ),
          routineSlot: RoutineSlot.firstFromValue(item.routineSlot),
          routineSlots: RoutineSlot.listFromValue(item.routineSlot),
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
      totalItems: progress.totalItems,
      topActiveItems: topActiveItems,
      allPendingItems: allPendingItems,
    );
  });
});

// ─── Overall progress ─────────────────────────────────────────────────────────

/// The day's summary exactly as the stats screen computes it (same
/// calculator, same prayer weights, reading and reflection included), so Home
/// and the stats screen always show the same percentage for a day.
final homeDaySummaryProvider =
    StreamProvider.family<DayOverallSummary, DateTime>((ref, date) {
      return ref
          .watch(dayDetailRepositoryProvider)
          .watchDay(AppDateUtils.dateOnly(date))
          .map((report) => report.summary);
    });

final homeDailyProgressProvider =
    Provider.family<AsyncValue<double?>, DateTime>((ref, date) {
      return ref
          .watch(homeDaySummaryProvider(date))
          .whenData(homeProgressFromSummary);
    });

/// Today's completed steps as the stats screen counts them.
final homeTodayCompletedStepsProvider = Provider<int?>((ref) {
  final today = ref.watch(todayDateProvider);
  return ref.watch(homeDaySummaryProvider(today)).asData?.value.completedCount;
});

/// Null when the day has nothing to track (no prayers or items).
double? homeProgressFromSummary(DayOverallSummary summary) {
  return summary.targetCount == 0 ? null : summary.overallProgress;
}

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

/// Returns the current streak with the same rule as the Stats screen
/// (overall progress of at least 85% a day). Counting "any activity" gave a
/// different number, and skipped days without a snapshot row.
final homeStreakProvider = FutureProvider<int>((ref) async {
  await ref.watch(statsSnapshotBackfillProvider.future);
  final today = ref.watch(todayDateProvider);
  return ref.watch(periodStatsRepositoryProvider).loadCurrentStreak(today);
});

final yesterdayProgressProvider = Provider<AsyncValue<double?>>((ref) {
  final today = ref.watch(todayDateProvider);
  final yesterday = AppDateUtils.dateOnly(
    today.subtract(const Duration(days: 1)),
  );
  return ref.watch(homeDailyProgressProvider(yesterday));
});
