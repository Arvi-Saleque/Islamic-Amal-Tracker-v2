import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/routine_time_key.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../../tracker/presentation/reading/widgets/reading_helpers.dart';
import '../models/routine_item_progress.dart';
import '../widgets/routine_helpers.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../../tracker/presentation/dhikr/widgets/dhikr_helpers.dart';

final _dailyAmalLogsProvider = StreamProvider.autoDispose
    .family<List<DailyAmalLog>, DateTime>(
      (ref, date) => ref
          .watch(trackerRepositoryProvider)
          // Habits' ticks too: they are amal-style logs the amal lists
          // leave out.
          .watchRoutineTickLogsForDate(date),
    );

final _dhikrLogsProvider = StreamProvider.autoDispose
    .family<List<DhikrLog>, DateTime>(
      (ref, date) =>
          ref.watch(trackerRepositoryProvider).watchDhikrLogsForDate(date),
    );

final _readingLogsProvider = StreamProvider.autoDispose
    .family<List<ReadingLog>, DateTime>(
      (ref, date) =>
          ref.watch(trackerRepositoryProvider).watchReadingLogsForDate(date),
    );

final _gunahLogsProvider = StreamProvider.autoDispose
    .family<List<GunahLog>, DateTime>(
      (ref, date) =>
          ref.watch(trackerRepositoryProvider).watchGunahLogsForDate(date),
    );

/// Today's progress of every routine time's items (built-in and own times;
/// keys of times that no longer exist are kept, the page leaves them out).
final routineProgressProvider =
    Provider.autoDispose<AsyncValue<Map<RoutineTimeKey, RoutineSlotSummary>>>(
      (ref) => ref.watch(
        routineProgressForDayProvider(ref.watch(todayDateProvider)),
      ),
    );

/// The routine progress of [day] (a date at 00:00). The day a routine time
/// belongs to: a time carried over past midnight ("(গত রাত)") belongs to
/// the day before until Fajr, so it shows and writes that day's logs
/// (routine review #7, 2026-11-18: the day starts at Fajr).
final routineProgressForDayProvider = Provider.autoDispose
    .family<AsyncValue<Map<RoutineTimeKey, RoutineSlotSummary>>, DateTime>((
      ref,
      day,
    ) {
      final routineItemsAsync = ref.watch(routineItemsByTimeProvider);
      final dailyAmalAsync = ref.watch(_dailyAmalLogsProvider(day));
      final dhikrAsync = ref.watch(_dhikrLogsProvider(day));
      final readingAsync = ref.watch(_readingLogsProvider(day));
      final gunahAsync = ref.watch(_gunahLogsProvider(day));

      if (routineItemsAsync.isLoading ||
          dailyAmalAsync.isLoading ||
          dhikrAsync.isLoading ||
          readingAsync.isLoading ||
          gunahAsync.isLoading) {
        // If we have previous data, we can keep showing it while loading
        if (routineItemsAsync.hasValue &&
            dailyAmalAsync.hasValue &&
            dhikrAsync.hasValue &&
            readingAsync.hasValue &&
            gunahAsync.hasValue) {
          // Continue below to return data
        } else {
          return const AsyncLoading();
        }
      }

      if (routineItemsAsync.hasError) {
        return AsyncError(
          routineItemsAsync.error!,
          routineItemsAsync.stackTrace!,
        );
      }
      if (dailyAmalAsync.hasError) {
        return AsyncError(dailyAmalAsync.error!, dailyAmalAsync.stackTrace!);
      }
      if (dhikrAsync.hasError) {
        return AsyncError(dhikrAsync.error!, dhikrAsync.stackTrace!);
      }
      if (readingAsync.hasError) {
        return AsyncError(readingAsync.error!, readingAsync.stackTrace!);
      }
      if (gunahAsync.hasError) {
        return AsyncError(gunahAsync.error!, gunahAsync.stackTrace!);
      }

      final routineItems = routineItemsAsync.value ?? {};
      final dailyAmalLogs = dailyAmalAsync.value ?? [];
      final dhikrLogs = dhikrAsync.value ?? [];
      final readingLogs = readingAsync.value ?? [];
      final gunahLogs = gunahAsync.value ?? [];

      final summaryMap = <RoutineTimeKey, RoutineSlotSummary>{};

      for (final slot in routineItems.keys) {
        final items = routineItems[slot]!;
        final progressItems = <RoutineItemProgress>[];
        int completedCount = 0;

        for (final item in items) {
          double progress = 0.0;
          bool isComplete = false;

          double? compCount;
          double? tgtCount;
          String? itemUnit;
          String? reflStatus;
          ReadingLog? rLog;
          GunahLog? gLog;
          Map<String, int>? sCounts;
          Map<String, double>? sValues;

          final secStr = item.section.toLowerCase().trim();
          final section = secStr == 'reflection'
              ? TrackerSection.gunah
              : TrackerSection.values.firstWhere(
                  (s) => s.value == item.section,
                  orElse: () => TrackerSection.dailyAmal,
                );

          switch (section) {
            case TrackerSection.dailyAmal:
            case TrackerSection.habit:
              final log = dailyAmalLogs
                  .where((l) => l.trackerItemId == item.id)
                  .firstOrNull;
              if (log != null && log.isCompleted) {
                progress = 1.0;
                isComplete = true;
              }
              break;
            case TrackerSection.dhikr:
              final log = dhikrLogs
                  .where((l) => l.trackerItemId == item.id)
                  .firstOrNull;
              final completed = log?.completedCount ?? 0;
              // Same target as the dhikr screen (today: the item's current
              // one), so both show the same progress.
              final target = dhikrTargetFor(item, log);

              compCount = completed.toDouble();
              tgtCount = target.toDouble();

              if (log?.sessionCountsJson != null &&
                  log!.sessionCountsJson!.isNotEmpty) {
                try {
                  final decoded = jsonDecode(log.sessionCountsJson!);
                  sCounts = (decoded as Map<String, dynamic>).map(
                    (key, value) => MapEntry(key, (value as num).toInt()),
                  );
                } catch (_) {}
              }

              // Determine slot-specific target
              final sessionTarget = getSessionTargetForSlot(item, slot);
              if (sessionTarget != null && sessionTarget > 0) {
                final sessionCount = sCounts?[slot.value] ?? 0;
                progress = (sessionCount / sessionTarget).clamp(0.0, 1.0);
                isComplete = sessionCount >= sessionTarget;
              } else {
                if (target > 0) {
                  progress = (completed / target).clamp(0.0, 1.0);
                } else if (completed > 0) {
                  progress = 1.0;
                }
                isComplete = progress >= 1.0;
              }
              break;
            case TrackerSection.reading:
              final log = readingLogs
                  .where((l) => l.trackerItemId == item.id)
                  .firstOrNull;
              rLog = log;

              compCount = log?.completedValue ?? 0.0;
              tgtCount = log?.targetValue ?? item.targetValue ?? 0.0;
              itemUnit = log?.unit ?? item.unit;

              if (log?.sessionValuesJson != null &&
                  log!.sessionValuesJson!.isNotEmpty) {
                try {
                  final decoded = jsonDecode(log.sessionValuesJson!);
                  sValues = (decoded as Map<String, dynamic>).map(
                    (key, value) => MapEntry(key, (value as num).toDouble()),
                  );
                } catch (_) {}
              }

              // Determine slot-specific target
              final sessionTarget = getSessionTargetForSlot(item, slot);
              if (sessionTarget != null && sessionTarget > 0) {
                final sessionCount = sValues?[slot.value] ?? 0.0;
                progress = (sessionCount / sessionTarget).clamp(0.0, 1.0);
                isComplete = sessionCount >= sessionTarget;
              } else {
                progress = readingProgressFor(item, log);
                isComplete = progress >= 1.0;
              }
              break;
            case TrackerSection.gunah:
              final log = gunahLogs
                  .where((l) => l.trackerItemId == item.id)
                  .firstOrNull;
              gLog = log;
              if (log != null) {
                reflStatus = log.status;
                final status = GunahStatus.values.firstWhere(
                  (s) => s.value == log.status,
                  orElse: () => GunahStatus.notMarked,
                );
                if (status == GunahStatus.cleanDay ||
                    status == GunahStatus.resisted ||
                    status == GunahStatus.repented) {
                  progress = 1.0;
                  isComplete = true;
                }
              }
              break;
          }

          if (isComplete) {
            completedCount++;
          }

          progressItems.add(
            RoutineItemProgress(
              item: item,
              progress: progress,
              isComplete: isComplete,
              completedCount: compCount,
              targetCount: tgtCount,
              unit: itemUnit,
              reflectionStatus: reflStatus,
              readingLog: rLog,
              gunahLog: gLog,
              sessionCounts: sCounts,
              sessionValues: sValues,
            ),
          );
        }

        final slotProgress = items.isNotEmpty
            ? completedCount / items.length
            : 0.0;

        summaryMap[slot] = RoutineSlotSummary(
          time: slot,
          items: progressItems,
          completedCount: completedCount,
          totalCount: items.length,
          progress: slotProgress,
        );
      }

      return AsyncData(summaryMap);
    });
