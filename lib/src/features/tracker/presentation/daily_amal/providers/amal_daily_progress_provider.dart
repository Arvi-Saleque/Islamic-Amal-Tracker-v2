import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/utils/app_date_utils.dart';
import '../../../data/tracker_repository.dart';
import 'selected_daily_amal_category_controller.dart';

class AmalDailyProgress {
  const AmalDailyProgress({
    required this.completed,
    required this.total,
    required this.items,
    required this.logsByItemId,
  });

  final int completed;
  final int total;
  final List<TrackerItem> items;
  final Map<String, DailyAmalLog> logsByItemId;

  double get progress => total == 0 ? 0.0 : completed / total;
}

final dailyAmalLogsForDateProvider =
    StreamProvider.family<List<DailyAmalLog>, DateTime>((ref, rawDate) {
      ref.watch(dailyAmalBootstrapProvider);
      final date = AppDateUtils.dateOnly(rawDate);
      return ref
          .watch(trackerRepositoryProvider)
          .watchDailyAmalLogsForDate(date);
    });

/// Daily amal items as they were on [rawDate]. Unlike [dailyAmalItemsProvider]
/// this does not follow the date picked on the amal screen, so Home and other
/// callers that ask for a specific day get that day's items.
final dailyAmalItemsForDateProvider =
    StreamProvider.family<List<TrackerItem>, DateTime>((ref, rawDate) {
      ref.watch(dailyAmalBootstrapProvider);
      final date = AppDateUtils.dateOnly(rawDate);
      return ref
          .watch(trackerRepositoryProvider)
          .watchItems(TrackerSection.dailyAmal, forDate: date);
    });

final amalDailyProgressProvider =
    Provider.family<AsyncValue<AmalDailyProgress>, DateTime>((ref, date) {
      final itemsAsync = ref.watch(dailyAmalItemsForDateProvider(date));
      final logsAsync = ref.watch(dailyAmalLogsForDateProvider(date));

      if (itemsAsync.hasError) {
        return AsyncValue.error(itemsAsync.error!, itemsAsync.stackTrace!);
      }
      if (logsAsync.hasError) {
        return AsyncValue.error(logsAsync.error!, logsAsync.stackTrace!);
      }
      if (itemsAsync.isLoading || logsAsync.isLoading) {
        return const AsyncValue.loading();
      }

      final items = itemsAsync.requireValue;
      final logs = logsAsync.requireValue;
      final logsByItemId = {for (final log in logs) log.trackerItemId: log};

      final completed = items
          .where((item) => logsByItemId[item.id]?.isCompleted ?? false)
          .length;
      final total = items.length;

      return AsyncValue.data(
        AmalDailyProgress(
          completed: completed,
          total: total,
          items: items,
          logsByItemId: logsByItemId,
        ),
      );
    });
