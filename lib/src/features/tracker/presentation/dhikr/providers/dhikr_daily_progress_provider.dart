import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../widgets/dhikr_helpers.dart';
import 'selected_dhikr_date_controller.dart';

class DhikrDailyProgress {
  const DhikrDailyProgress({
    required this.rawCompletedCount,
    required this.creditedCompletedCount,
    required this.totalTarget,
    required this.completedItems,
    required this.totalItems,
    required this.items,
    required this.logsByItemId,
  });

  final int rawCompletedCount;
  final int creditedCompletedCount;
  final int totalTarget;
  final int completedItems;
  final int totalItems;
  final List<TrackerItem> items;
  final Map<String, DhikrLog> logsByItemId;

  double get progress =>
      totalTarget == 0 ? 0.0 : creditedCompletedCount / totalTarget;
}

final dhikrDailyProgressProvider =
    Provider.family<AsyncValue<DhikrDailyProgress>, DateTime>((ref, date) {
      final itemsAsync = ref.watch(dhikrItemsProvider(date));
      final logsAsync = ref.watch(dhikrLogsProvider(date));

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
      final logMap = {for (final l in logs) l.trackerItemId: l};

      var rawCompletedCount = 0;
      var creditedCompletedCount = 0;
      var totalTarget = 0;
      var completedItems = 0;

      for (final item in items) {
        final log = logMap[item.id];
        final target = dhikrTargetFor(item, log);
        final completed = log?.completedCount ?? 0;

        rawCompletedCount += completed;

        if (target > 0) {
          totalTarget += target;
          creditedCompletedCount += completed.clamp(0, target).toInt();

          if (completed >= target) {
            completedItems++;
          }
        } else {
          if (completed > 0) {
            completedItems++;
          }
        }
      }

      return AsyncValue.data(
        DhikrDailyProgress(
          rawCompletedCount: rawCompletedCount,
          creditedCompletedCount: creditedCompletedCount,
          totalTarget: totalTarget,
          completedItems: completedItems,
          totalItems: items.length,
          items: items,
          logsByItemId: logMap,
        ),
      );
    });
