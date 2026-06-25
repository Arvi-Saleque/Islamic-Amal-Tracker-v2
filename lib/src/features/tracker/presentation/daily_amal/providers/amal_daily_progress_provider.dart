import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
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
    StreamProvider.family<List<DailyAmalLog>, DateTime>((ref, date) {
      ref.watch(dailyAmalBootstrapProvider);
      return ref
          .watch(trackerRepositoryProvider)
          .watchDailyAmalLogsForDate(date);
    });

final amalDailyProgressProvider =
    Provider.family<AsyncValue<AmalDailyProgress>, DateTime>((ref, date) {
      final itemsAsync = ref.watch(dailyAmalItemsProvider);
      final logsAsync = ref.watch(dailyAmalLogsForDateProvider(date));

      if (itemsAsync.isLoading || logsAsync.isLoading) {
        return const AsyncValue.loading();
      }
      if (itemsAsync.hasError) {
        return AsyncValue.error(itemsAsync.error!, itemsAsync.stackTrace!);
      }
      if (logsAsync.hasError) {
        return AsyncValue.error(logsAsync.error!, logsAsync.stackTrace!);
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
