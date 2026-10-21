import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/providers/amal_daily_progress_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/providers/selected_daily_amal_category_controller.dart';

TrackerItem buildTrackerItem({
  required String id,
  required String title,
  bool isArchived = false,
  required DateTime date,
}) {
  return TrackerItem(
    id: id,
    remoteId: id,
    section: 'amal',
    categoryId: 'c1',
    title: title,
    trackerType: 'boolean',
    iconKey: 'icon',
    colorToken: 'color',
    sortOrder: 1,
    isDefault: false,
    isFavorite: false,
    isArchived: isArchived,
    reminderEnabled: false,
    syncStatus: 'synced',
    version: 1,
    createdAt: date,
    updatedAt: date,
  );
}

DailyAmalLog buildDailyAmalLog({
  required String id,
  required String trackerItemId,
  required DateTime date,
  bool isCompleted = true,
}) {
  return DailyAmalLog(
    id: id,
    remoteId: id,
    trackerItemId: trackerItemId,
    logDate: date,
    isCompleted: isCompleted,
    syncStatus: 'synced',
    version: 1,
    createdAt: date,
    updatedAt: date,
  );
}

void main() {
  group('AmalDailyProgress', () {
    test('calculates progress correctly for basic items', () async {
      final date = DateTime(2023, 1, 1);
      final items = [
        buildTrackerItem(id: '1', title: 'A', date: date),
        buildTrackerItem(id: '2', title: 'B', date: date),
      ];

      final logs = [
        buildDailyAmalLog(id: 'log1', trackerItemId: '1', date: date),
      ];

      final container = ProviderContainer(
        overrides: [
          dailyAmalBootstrapProvider.overrideWith((ref) => null),
          dailyAmalItemsForDateProvider(
            date,
          ).overrideWith((ref) => Stream.value(items)),
          dailyAmalLogsForDateProvider(
            date,
          ).overrideWith((ref) => Stream.value(logs)),
        ],
      );

      final sub = container.listen(amalDailyProgressProvider(date), (_, __) {});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final result = container.read(amalDailyProgressProvider(date));
      expect(result.isLoading, isFalse);
      expect(result.hasValue, isTrue);

      final progress = result.requireValue;
      expect(progress.total, 2);
      expect(progress.completed, 1);
      expect(progress.progress, 0.5);

      sub.close();
      container.dispose();
    });

    test('ignores logs for items that are not in the items list', () async {
      final date = DateTime(2023, 1, 1);
      final items = [buildTrackerItem(id: '1', title: 'A', date: date)];

      final logs = [
        buildDailyAmalLog(id: 'log1', trackerItemId: '1', date: date),
        buildDailyAmalLog(
          id: 'log2',
          trackerItemId: 'archived_item',
          date: date,
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          dailyAmalBootstrapProvider.overrideWith((ref) => null),
          dailyAmalItemsForDateProvider(
            date,
          ).overrideWith((ref) => Stream.value(items)),
          dailyAmalLogsForDateProvider(
            date,
          ).overrideWith((ref) => Stream.value(logs)),
        ],
      );

      final sub = container.listen(amalDailyProgressProvider(date), (_, __) {});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final result = container.read(amalDailyProgressProvider(date));
      final progress = result.requireValue;
      expect(progress.total, 1);
      expect(progress.completed, 1);
      expect(progress.progress, 1.0);

      sub.close();
      container.dispose();
    });

    test('maintains loading state if logs are loading', () async {
      final date = DateTime(1999, 1, 1);

      final container = ProviderContainer(
        overrides: [
          dailyAmalBootstrapProvider.overrideWith((ref) => null),
          dailyAmalItemsForDateProvider(
            date,
          ).overrideWith((ref) => Stream.value([])),
          dailyAmalLogsForDateProvider(
            date,
          ).overrideWith((ref) => const Stream.empty()),
        ],
      );

      final sub = container.listen(amalDailyProgressProvider(date), (_, __) {});
      await Future<void>.delayed(Duration.zero);

      final result = container.read(amalDailyProgressProvider(date));
      expect(result.isLoading, isTrue);

      sub.close();
      container.dispose();
    });

    test('propagates error if logs throw error', () async {
      final date = DateTime(2000, 1, 1);

      final container = ProviderContainer(
        overrides: [
          dailyAmalBootstrapProvider.overrideWith((ref) => null),
          dailyAmalItemsForDateProvider(
            date,
          ).overrideWith((ref) => Stream.value([])),
          dailyAmalLogsForDateProvider(
            date,
          ).overrideWith((ref) => Stream.error('Test error')),
        ],
      );

      final sub = container.listen(amalDailyProgressProvider(date), (_, __) {});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final result = container.read(amalDailyProgressProvider(date));
      expect(result.hasError, isTrue);

      sub.close();
      container.dispose();
    });

    test(
      'uses the items of the asked date, not the date picked on the amal screen',
      () async {
        final today = DateTime(2026, 10, 21);
        final todayItems = [
          buildTrackerItem(id: 'old', title: 'Old', date: today),
          buildTrackerItem(id: 'new', title: 'Added today', date: today),
        ];
        // What the amal screen shows for an older picked day.
        final pickedDayItems = [
          buildTrackerItem(id: 'old', title: 'Old', date: today),
          buildTrackerItem(id: 'archived', title: 'Archived', date: today),
        ];

        final container = ProviderContainer(
          overrides: [
            dailyAmalBootstrapProvider.overrideWith((ref) => null),
            dailyAmalItemsProvider.overrideWith(
              (ref) => Stream.value(pickedDayItems),
            ),
            dailyAmalItemsForDateProvider(
              today,
            ).overrideWith((ref) => Stream.value(todayItems)),
            dailyAmalLogsForDateProvider(today).overrideWith(
              (ref) => Stream.value([
                buildDailyAmalLog(id: 'l1', trackerItemId: 'new', date: today),
              ]),
            ),
          ],
        );

        final sub = container.listen(
          amalDailyProgressProvider(today),
          (_, _) {},
        );
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        final progress = container
            .read(amalDailyProgressProvider(today))
            .requireValue;
        expect(progress.items.map((item) => item.id), ['old', 'new']);
        expect(progress.completed, 1);
        expect(progress.total, 2);

        sub.close();
        container.dispose();
      },
    );
  });
}
