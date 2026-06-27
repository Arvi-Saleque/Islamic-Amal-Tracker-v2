import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/providers/dhikr_daily_progress_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/widgets/dhikr_helpers.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/providers/selected_dhikr_date_controller.dart';

TrackerItem buildTrackerItem({
  required String id,
  required String title,
  required int targetCount,
  bool isArchived = false,
  required DateTime date,
}) {
  return TrackerItem(
    id: id,
    remoteId: id,
    section: 'dhikr',
    categoryId: 'c1',
    title: title,
    trackerType: 'counter',
    iconKey: 'icon',
    colorToken: 'color',
    sortOrder: 1,
    isDefault: false,
    isFavorite: false,
    isArchived: isArchived,
    reminderEnabled: false,
    syncStatus: 'synced',
    version: 1,
    targetValue: targetCount.toDouble(),
    createdAt: date,
    updatedAt: date,
  );
}

DhikrLog buildDhikrLog({
  required String id,
  required String trackerItemId,
  required DateTime date,
  required int completedCount,
  required int targetCount,
}) {
  return DhikrLog(
    id: id,
    remoteId: id,
    trackerItemId: trackerItemId,
    logDate: date,
    completedCount: completedCount,
    targetCount: targetCount,
    sessionCount: 0,
    syncStatus: 'synced',
    version: 1,
    createdAt: date,
    updatedAt: date,
  );
}

void main() {
  group('DhikrDailyProgress', () {
    test('calculates progress correctly for basic items', () async {
      final date = DateTime(2023, 1, 1);
      final items = [
        buildTrackerItem(id: '1', title: 'A', targetCount: 33, date: date),
        buildTrackerItem(id: '2', title: 'B', targetCount: 33, date: date),
      ];

      final logs = [
        buildDhikrLog(
          id: 'log1',
          trackerItemId: '1',
          date: date,
          completedCount: 33,
          targetCount: 33,
        ),
        buildDhikrLog(
          id: 'log2',
          trackerItemId: '2',
          date: date,
          completedCount: 10,
          targetCount: 33,
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          dhikrBootstrapProvider.overrideWith((ref) => null),
          dhikrItemsProvider.overrideWith((ref) => Stream.value(items)),
          dhikrLogsProvider(date).overrideWith((ref) => Stream.value(logs)),
        ],
      );

      final sub = container.listen(
        dhikrDailyProgressProvider(date),
        (_, __) {},
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final result = container.read(dhikrDailyProgressProvider(date));
      expect(result.isLoading, isFalse);
      expect(result.hasValue, isTrue);

      final progress = result.requireValue;
      expect(progress.totalTarget, 66);
      expect(progress.rawCompletedCount, 43);
      expect(progress.creditedCompletedCount, 43);
      expect(progress.completedItems, 1);
      expect(progress.totalItems, 2);
      expect(progress.progress, 43 / 66);

      sub.close();
      container.dispose();
    });

    test('over-completion does not produce progress above 100%', () async {
      final date = DateTime(2023, 1, 1);
      final items = [
        buildTrackerItem(id: '1', title: 'A', targetCount: 33, date: date),
      ];

      final logs = [
        buildDhikrLog(
          id: 'log1',
          trackerItemId: '1',
          date: date,
          completedCount: 100,
          targetCount: 33,
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          dhikrBootstrapProvider.overrideWith((ref) => null),
          dhikrItemsProvider.overrideWith((ref) => Stream.value(items)),
          dhikrLogsProvider(date).overrideWith((ref) => Stream.value(logs)),
        ],
      );

      final sub = container.listen(
        dhikrDailyProgressProvider(date),
        (_, __) {},
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final result = container.read(dhikrDailyProgressProvider(date));
      final progress = result.requireValue;

      expect(progress.totalTarget, 33);
      expect(progress.rawCompletedCount, 100);
      expect(progress.creditedCompletedCount, 33); // Capped at target
      expect(progress.progress, 1.0); // Never > 1.0

      sub.close();
      container.dispose();
    });

    test(
      'over-completion of one item does not compensate for an unfinished item',
      () async {
        final date = DateTime(2023, 1, 1);
        final items = [
          buildTrackerItem(id: '1', title: 'A', targetCount: 33, date: date),
          buildTrackerItem(id: '2', title: 'B', targetCount: 33, date: date),
        ];

        final logs = [
          buildDhikrLog(
            id: 'log1',
            trackerItemId: '1',
            date: date,
            completedCount: 100,
            targetCount: 33,
          ),
          buildDhikrLog(
            id: 'log2',
            trackerItemId: '2',
            date: date,
            completedCount: 0,
            targetCount: 33,
          ),
        ];

        final container = ProviderContainer(
          overrides: [
            dhikrBootstrapProvider.overrideWith((ref) => null),
            dhikrItemsProvider.overrideWith((ref) => Stream.value(items)),
            dhikrLogsProvider(date).overrideWith((ref) => Stream.value(logs)),
          ],
        );

        final sub = container.listen(
          dhikrDailyProgressProvider(date),
          (_, __) {},
        );
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        final result = container.read(dhikrDailyProgressProvider(date));
        final progress = result.requireValue;

        expect(progress.totalTarget, 66);
        expect(progress.rawCompletedCount, 100);
        expect(
          progress.creditedCompletedCount,
          33,
        ); // Only item 1 gets credit up to 33
        expect(progress.progress, 0.5); // (33 + 0) / 66

        sub.close();
        container.dispose();
      },
    );

    test('ignores logs for items that are not in the items list', () async {
      final date = DateTime(2023, 1, 1);
      final items = [
        buildTrackerItem(id: '1', title: 'A', targetCount: 33, date: date),
      ];

      final logs = [
        buildDhikrLog(
          id: 'log1',
          trackerItemId: '1',
          date: date,
          completedCount: 33,
          targetCount: 33,
        ),
        buildDhikrLog(
          id: 'log2',
          trackerItemId: 'archived_item',
          date: date,
          completedCount: 33,
          targetCount: 33,
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          dhikrBootstrapProvider.overrideWith((ref) => null),
          dhikrItemsProvider.overrideWith((ref) => Stream.value(items)),
          dhikrLogsProvider(date).overrideWith((ref) => Stream.value(logs)),
        ],
      );

      final sub = container.listen(
        dhikrDailyProgressProvider(date),
        (_, __) {},
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final result = container.read(dhikrDailyProgressProvider(date));
      final progress = result.requireValue;

      expect(progress.totalTarget, 33);
      expect(progress.rawCompletedCount, 33);
      expect(progress.progress, 1.0);

      sub.close();
      container.dispose();
    });

    test('maintains loading state if logs are loading', () async {
      final date = DateTime(1999, 1, 1);

      final container = ProviderContainer(
        overrides: [
          dhikrBootstrapProvider.overrideWith((ref) => null),
          dhikrItemsProvider.overrideWith((ref) => Stream.value([])),
          dhikrLogsProvider(date).overrideWith((ref) => const Stream.empty()),
        ],
      );

      final sub = container.listen(
        dhikrDailyProgressProvider(date),
        (_, __) {},
      );

      await Future<void>.delayed(Duration.zero);

      final result = container.read(dhikrDailyProgressProvider(date));
      expect(result.isLoading, isTrue);

      sub.close();
      container.dispose();
    });

    test('propagates error if logs throw error', () async {
      final date = DateTime(2000, 1, 1);

      final container = ProviderContainer(
        overrides: [
          dhikrBootstrapProvider.overrideWith((ref) => null),
          dhikrItemsProvider.overrideWith((ref) => Stream.value([])),
          dhikrLogsProvider(
            date,
          ).overrideWith((ref) => Stream.error('Test error')),
        ],
      );

      final sub = container.listen(
        dhikrDailyProgressProvider(date),
        (_, __) {},
      );

      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final result = container.read(dhikrDailyProgressProvider(date));
      expect(result.hasError, isTrue);

      sub.close();
      container.dispose();
    });
  });
}
