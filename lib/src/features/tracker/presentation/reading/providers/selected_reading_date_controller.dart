import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/database/database_provider.dart';
import '../../../../../core/utils/app_date_utils.dart';
import '../../../../reminders/data/reminder_repository.dart';
import '../../../data/tracker_repository.dart';

final selectedReadingDateProvider =
    NotifierProvider<SelectedReadingDateController, DateTime>(
      SelectedReadingDateController.new,
    );

class SelectedReadingDateController extends Notifier<DateTime> {
  @override
  DateTime build() => AppDateUtils.dateOnly(DateTime.now());

  void previousDay() {
    state = AppDateUtils.dateOnly(state.subtract(const Duration(days: 1)));
  }

  void nextDay() {
    state = AppDateUtils.dateOnly(state.add(const Duration(days: 1)));
  }

  void today() {
    state = AppDateUtils.dateOnly(DateTime.now());
  }
}

final readingBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final readingItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  ref.watch(readingBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.reading);
});

final readingCategoriesProvider = StreamProvider<List<TrackerCategory>>((ref) {
  ref.watch(readingBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.reading);
});

final readingLogsProvider = StreamProvider.family<List<ReadingLog>, DateTime>((
  ref,
  date,
) {
  ref.watch(readingBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchReadingLogsForDate(date);
});

final readingReminderRulesProvider = StreamProvider<List<ReminderRule>>((ref) {
  ref.watch(readingBootstrapProvider);
  final items =
      ref.watch(readingItemsProvider).whenOrNull(data: (value) => value) ??
      const <TrackerItem>[];

  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(
        targetType: ReminderTargetType.trackerItem,
        targetIds: [for (final item in items) item.id],
      );
});
