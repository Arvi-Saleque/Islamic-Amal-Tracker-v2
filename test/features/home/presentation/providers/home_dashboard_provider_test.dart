import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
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

  group('Home Dashboard Providers logic', () {
    late ProviderContainer container;

    tearDown(() {
      container.dispose();
    });

    test(
      'calculates overall progress correctly when all data is present',
      () async {
        final date = DateTime(2023, 1, 1);

        container = ProviderContainer(
          overrides: [
            prayerSummaryForDateProvider(date).overrideWithValue(
              const AsyncValue.data(
                HomePrayerSummary(completed: 2, total: 5, prayers: []),
              ),
            ),
            amalDailyProgressProvider(date).overrideWith(
              (ref) => const AsyncValue.data(
                AmalDailyProgress(
                  total: 4,
                  completed: 3,
                  items: [],
                  logsByItemId: {},
                ),
              ),
            ),
            dhikrDailyProgressProvider(date).overrideWith(
              (ref) => const AsyncValue.data(
                DhikrDailyProgress(
                  totalTarget: 100,
                  rawCompletedCount: 80,
                  creditedCompletedCount: 80,
                  completedItems: 0,
                  totalItems: 0,
                  items: [],
                  logsByItemId: {},
                ),
              ),
            ),
          ],
        );

        final result = container.read(homeDailyProgressProvider(date));
        expect(result.isLoading, isFalse);
        expect(result.hasValue, isTrue);

        final overall = result.requireValue;
        expect(overall, closeTo(0.65, 0.001));
      },
    );

    test('ignores sections with 0 total in overall calculation', () async {
      final date = DateTime(2023, 1, 1);

      container = ProviderContainer(
        overrides: [
          prayerSummaryForDateProvider(date).overrideWithValue(
            const AsyncValue.data(
              HomePrayerSummary(completed: 2, total: 5, prayers: []),
            ),
          ),
          amalDailyProgressProvider(date).overrideWith(
            (ref) => const AsyncValue.data(
              AmalDailyProgress(
                total: 0,
                completed: 0,
                items: [],
                logsByItemId: {},
              ), // Ignored
            ),
          ),
          dhikrDailyProgressProvider(date).overrideWith(
            (ref) => const AsyncValue.data(
              DhikrDailyProgress(
                totalTarget: 100,
                rawCompletedCount: 80,
                creditedCompletedCount: 80,
                completedItems: 0,
                totalItems: 0,
                items: [],
                logsByItemId: {},
              ),
            ),
          ),
        ],
      );

      final result = container.read(homeDailyProgressProvider(date));
      final overall = result.requireValue;
      expect(overall, closeTo(0.60, 0.001));
    });

    test('returns null if all sections have 0 total', () async {
      final date = DateTime(2023, 1, 1);

      container = ProviderContainer(
        overrides: [
          prayerSummaryForDateProvider(date).overrideWithValue(
            const AsyncValue.data(
              HomePrayerSummary(completed: 0, total: 0, prayers: []),
            ),
          ),
          amalDailyProgressProvider(date).overrideWith(
            (ref) => const AsyncValue.data(
              AmalDailyProgress(
                total: 0,
                completed: 0,
                items: [],
                logsByItemId: {},
              ),
            ),
          ),
          dhikrDailyProgressProvider(date).overrideWith(
            (ref) => const AsyncValue.data(
              DhikrDailyProgress(
                totalTarget: 0,
                rawCompletedCount: 0,
                creditedCompletedCount: 0,
                completedItems: 0,
                totalItems: 0,
                items: [],
                logsByItemId: {},
              ),
            ),
          ),
        ],
      );

      final result = container.read(homeDailyProgressProvider(date));
      expect(result.requireValue, isNull);
    });

    test('propagates loading state if any provider is loading', () async {
      final date = DateTime(2023, 1, 1);

      container = ProviderContainer(
        overrides: [
          prayerSummaryForDateProvider(date).overrideWithValue(
            const AsyncValue.data(
              HomePrayerSummary(completed: 2, total: 5, prayers: []),
            ),
          ),
          amalDailyProgressProvider(
            date,
          ).overrideWith((ref) => const AsyncValue.loading()),
          dhikrDailyProgressProvider(date).overrideWith(
            (ref) => const AsyncValue.data(
              DhikrDailyProgress(
                totalTarget: 100,
                rawCompletedCount: 80,
                creditedCompletedCount: 80,
                completedItems: 0,
                totalItems: 0,
                items: [],
                logsByItemId: {},
              ),
            ),
          ),
        ],
      );

      final result = container.read(homeDailyProgressProvider(date));
      expect(result.isLoading, isTrue);
      expect(result.hasValue, isFalse);
    });

    test('propagates error state if any provider has error', () async {
      final date = DateTime(2023, 1, 1);

      container = ProviderContainer(
        overrides: [
          prayerSummaryForDateProvider(date).overrideWithValue(
            const AsyncValue.data(
              HomePrayerSummary(completed: 2, total: 5, prayers: []),
            ),
          ),
          amalDailyProgressProvider(date).overrideWith(
            (ref) => const AsyncValue.data(
              AmalDailyProgress(
                total: 0,
                completed: 0,
                items: [],
                logsByItemId: {},
              ),
            ),
          ),
          dhikrDailyProgressProvider(date).overrideWith(
            (ref) => AsyncValue.error('Test Error', StackTrace.empty),
          ),
        ],
      );

      final result = container.read(homeDailyProgressProvider(date));
      expect(result.hasError, isTrue);
    });
  });
}
