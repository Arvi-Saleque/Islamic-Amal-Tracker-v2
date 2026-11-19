import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/stats_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_dashboard_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/providers/amal_daily_progress_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/providers/dhikr_daily_progress_provider.dart';

void main() {
  group('Daily Progress Models', () {
    test('AmalDailyProgress calculates progress correctly', () {
      final progress = const AmalDailyProgress(
        total: 5,
        completed: 2,
        items: [],
        logsByItemId: {},
      );
      expect(progress.progress, equals(2 / 5));
    });

    test('AmalDailyProgress handles zero total items', () {
      final progress = const AmalDailyProgress(
        total: 0,
        completed: 0,
        items: [],
        logsByItemId: {},
      );
      expect(progress.progress, equals(0.0));
    });

    test('DhikrDailyProgress calculates progress correctly', () {
      final progress = const DhikrDailyProgress(
        totalTarget: 10,
        rawCompletedCount: 5,
        creditedCompletedCount: 5,
        completedItems: 0,
        totalItems: 0,
        items: [],
        logsByItemId: {},
      );
      expect(progress.progress, equals(5 / 10));
    });

    test('DhikrDailyProgress handles zero total items', () {
      final progress = const DhikrDailyProgress(
        totalTarget: 0,
        rawCompletedCount: 0,
        creditedCompletedCount: 0,
        completedItems: 0,
        totalItems: 0,
        items: [],
        logsByItemId: {},
      );
      expect(progress.progress, equals(0.0));
    });
  });

  group('Home overall progress uses the stats calculation', () {
    late ProviderContainer container;

    tearDown(() {
      container.dispose();
    });

    DayOverallSummary summary({
      required double progress,
      required int target,
      int completed = 0,
    }) => DayOverallSummary(
      overallProgress: progress,
      completedCount: completed,
      targetCount: target,
      partialCount: 0,
      missedCount: 0,
      notMarkedCount: target - completed,
      statusCode: 'partial',
    );

    test('shows the stats screen\'s percentage for the day', () async {
      final date = DateTime(2023, 1, 1);
      container = ProviderContainer(
        overrides: [
          homeDaySummaryProvider(date).overrideWith(
            (ref) => Stream.value(summary(progress: 0.65, target: 10)),
          ),
        ],
      );
      final sub = container.listen(homeDailyProgressProvider(date), (_, _) {});
      await Future<void>.delayed(Duration.zero);

      expect(
        container.read(homeDailyProgressProvider(date)).requireValue,
        closeTo(0.65, 0.001),
      );
      sub.close();
    });

    test('returns null when the day has nothing to track', () async {
      final date = DateTime(2023, 1, 1);
      container = ProviderContainer(
        overrides: [
          homeDaySummaryProvider(date).overrideWith(
            (ref) => Stream.value(summary(progress: 0, target: 0)),
          ),
        ],
      );
      final sub = container.listen(homeDailyProgressProvider(date), (_, _) {});
      await Future<void>.delayed(Duration.zero);

      expect(
        container.read(homeDailyProgressProvider(date)).requireValue,
        isNull,
      );
      sub.close();
    });

    test('propagates loading and errors', () async {
      final date = DateTime(2023, 1, 1);
      container = ProviderContainer(
        // Riverpod 3 retries a failed provider (and shows loading meanwhile);
        // without retries the error must reach Home right away.
        retry: (_, _) => null,
        overrides: [
          homeDaySummaryProvider(
            date,
          ).overrideWith((ref) => const Stream<DayOverallSummary>.empty()),
          homeDaySummaryProvider(
            DateTime(2023, 1, 2),
          ).overrideWith((ref) => Stream.error('Test Error')),
        ],
      );
      final a = container.listen(homeDailyProgressProvider(date), (_, _) {});
      final b = container.listen(
        homeDailyProgressProvider(DateTime(2023, 1, 2)),
        (_, _) {},
      );
      await Future<void>.delayed(Duration.zero);

      expect(container.read(homeDailyProgressProvider(date)).isLoading, isTrue);
      expect(
        container
            .read(homeDailyProgressProvider(DateTime(2023, 1, 2)))
            .hasError,
        isTrue,
      );
      a.close();
      b.close();
    });
  });
}
