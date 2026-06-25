import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../widgets/dhikr_helpers.dart';
import 'selected_dhikr_date_controller.dart';

class DhikrDailyProgress {
  const DhikrDailyProgress({
    required this.completedCount,
    required this.totalCount,
    required this.completedItems,
    required this.totalItems,
    required this.items,
    required this.logsByItemId,
  });

  final int completedCount;
  final int totalCount;
  final int completedItems;
  final int totalItems;
  final List<TrackerItem> items;
  final Map<String, DhikrLog> logsByItemId;

  double get progress => totalCount == 0 ? 0.0 : completedCount / totalCount;
}

final dhikrDailyProgressProvider =
    Provider.family<AsyncValue<DhikrDailyProgress>, DateTime>((ref, date) {
      final itemsAsync = ref.watch(dhikrItemsProvider);
      final logsAsync = ref.watch(dhikrLogsProvider(date));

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
      final logMap = {for (final l in logs) l.trackerItemId: l};

      final totalCompleted = logs.fold<int>(0, (s, l) => s + l.completedCount);
      final totalTarget = items.fold<int>(
        0,
        (s, item) => s + dhikrTargetFor(item, logMap[item.id]),
      );

      int completedItems = 0;
      for (final item in items) {
        final log = logMap[item.id];
        final target = dhikrTargetFor(item, log);
        final done = log?.completedCount ?? 0;
        if (target > 0 && done >= target) {
          completedItems++;
        }
      }

      return AsyncValue.data(
        DhikrDailyProgress(
          completedCount: totalCompleted,
          totalCount: totalTarget,
          completedItems: completedItems,
          totalItems: items.length,
          items: items,
          logsByItemId: logMap,
        ),
      );
    });
