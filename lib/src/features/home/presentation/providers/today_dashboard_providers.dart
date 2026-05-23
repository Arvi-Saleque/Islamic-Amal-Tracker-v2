import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/database/database_provider.dart';
import '../../../dua/data/dua_repository.dart';
import '../../../prayer/data/prayer_repository.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../tracker/data/tracker_repository.dart';
import 'home_date_provider.dart';

final todayBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
  final jumuahTrackingEnabled = await ref.watch(
    jumuahTrackingEnabledProvider.future,
  );
  final today = ref.watch(todayDateProvider);
  await ref
      .watch(prayerRepositoryProvider)
      .ensurePrayerLogsForDate(
        today,
        jumuahTrackingEnabled: jumuahTrackingEnabled,
      );
});

final todayPrayerLogsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  final today = ref.watch(todayDateProvider);
  return ref.watch(prayerRepositoryProvider).watchPrayerLogsForDate(today);
});

final dailyAmalCategoriesProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.dailyAmal);
});

final dhikrCategoriesProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.dhikr);
});

final readingCategoriesProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.reading);
});

final gunahCategoriesProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.gunah);
});

final todayDuaCategoriesProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref.watch(duaRepositoryProvider).watchCategories();
});

final todayAmalItemsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.dailyAmal);
});

final todayAmalLogsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  final today = ref.watch(todayDateProvider);
  return ref.watch(trackerRepositoryProvider).watchDailyAmalLogsForDate(today);
});

final todayDhikrItemsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchItems(TrackerSection.dhikr);
});

final todayDhikrLogsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  final today = ref.watch(todayDateProvider);
  return ref.watch(trackerRepositoryProvider).watchDhikrLogsForDate(today);
});

final todayReadingLogsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  final today = ref.watch(todayDateProvider);
  return ref.watch(trackerRepositoryProvider).watchReadingLogsForDate(today);
});

final todayReflectionLogsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  final today = ref.watch(todayDateProvider);
  return ref.watch(trackerRepositoryProvider).watchGunahLogsForDate(today);
});

final todayReadingItemsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.reading);
});

final todayReflectionItemsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.gunah);
});
