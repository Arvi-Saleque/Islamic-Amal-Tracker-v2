import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_enums.dart';
import '../../../dua/data/dua_repository.dart';
import '../../../prayer/data/prayer_elapsed_sync_provider.dart';
import '../../../prayer/data/prayer_repository.dart';
import '../../../tracker/data/tracker_repository.dart';
import 'home_date_provider.dart';

final todayBootstrapProvider = FutureProvider<void>((ref) async {
  final today = ref.watch(todayDateProvider);
  await ref.watch(prayerLogsForDateBootstrapProvider(today).future);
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
  final today = ref.watch(todayDateProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.dailyAmal, forDate: today);
});

final todayAmalLogsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  final today = ref.watch(todayDateProvider);
  return ref.watch(trackerRepositoryProvider).watchDailyAmalLogsForDate(today);
});

final todayDhikrItemsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  final today = ref.watch(todayDateProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.dhikr, forDate: today);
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
  final today = ref.watch(todayDateProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.reading, forDate: today);
});

final todayReflectionItemsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  final today = ref.watch(todayDateProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.gunah, forDate: today);
});
