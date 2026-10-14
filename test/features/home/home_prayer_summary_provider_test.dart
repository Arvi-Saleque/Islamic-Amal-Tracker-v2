import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_dashboard_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/today_dashboard_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_elapsed_sync_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_service.dart';
import 'package:islamic_amal_tracker_v2/src/shared/providers/minute_ticker_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

import '../../helpers/prayer_repository_test_factory.dart';

void main() {
  test(
    'Home prayer summary waits for sync and reports elapsed Fajr missed',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final now = DateTime(2026, 5, 16, 7);
      final today = DateTime(2026, 5, 16);
      final prayerRepository = buildTestPrayerRepository(database: database);
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          prayerRepositoryProvider.overrideWithValue(prayerRepository),
          minuteTickerProvider.overrideWith(() => _FixedMinuteTicker(now)),
          prayerTimesProvider.overrideWith((ref, date) async {
            return PrayerTimesLoadResult(
              times: _timesFor(date),
              source: PrayerTimesSource.calculated,
            );
          }),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await database.close();
      });
      final subscription = container.listen(
        homePrayerSummaryProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(subscription.close);

      expect(container.read(homePrayerSummaryProvider).isLoading, isTrue);

      // Riverpod 3 pauses providers without listeners, so listen while
      // awaiting instead of a bare read().
      final syncSub = container.listen(
        prayerElapsedPendingSyncProvider(today).future,
        (_, _) {},
      );
      addTearDown(syncSub.close);
      await syncSub.read();
      final logsSub = container.listen(
        todayPrayerLogsProvider.future,
        (_, _) {},
      );
      addTearDown(logsSub.close);
      await logsSub.read();
      await Future<void>.delayed(Duration.zero);

      final summary = container.read(homePrayerSummaryProvider).requireValue;
      final fajr = summary.prayers.singleWhere(
        (prayer) => prayer.type.name == PrayerName.fajr.value,
      );
      final dhuhr = summary.prayers.singleWhere(
        (prayer) => prayer.type.name == PrayerName.dhuhr.value,
      );

      expect(fajr.status, FardStatus.missed);
      expect(dhuhr.status, FardStatus.notMarked);
    },
  );
}

DailyPrayerTimes _timesFor(DateTime date) {
  return DailyPrayerTimes(
    date: DateTime(date.year, date.month, date.day),
    fajr: const TimeOfDay(hour: 5, minute: 0),
    sunrise: const TimeOfDay(hour: 6, minute: 0),
    dhuhr: const TimeOfDay(hour: 12, minute: 0),
    asr: const TimeOfDay(hour: 15, minute: 0),
    maghrib: const TimeOfDay(hour: 18, minute: 0),
    isha: const TimeOfDay(hour: 20, minute: 0),
    timezone: 'Asia/Dhaka',
    methodName: 'Test',
  );
}

class _FixedMinuteTicker extends MinuteTicker {
  _FixedMinuteTicker(this.now);

  final DateTime now;

  @override
  DateTime build() => now;
}
