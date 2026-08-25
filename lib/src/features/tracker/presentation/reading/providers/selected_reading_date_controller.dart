import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/database/database_provider.dart';
import '../../../../../core/utils/app_date_utils.dart';
import '../../../../../core/utils/tracker_edit_date_policy.dart';
import '../../../../../shared/providers/rollover_aware_date_controller.dart';
import '../../../../reminders/data/reminder_repository.dart';
import '../../../data/tracker_repository.dart';

final selectedReadingDateProvider =
    NotifierProvider<SelectedReadingDateController, DateTime>(
      SelectedReadingDateController.new,
    );

class SelectedReadingDateController extends RolloverAwareDateController {
  void selectDate(DateTime date) {
    final normalizedDate = AppDateUtils.dateOnly(date);
    if (!TrackerEditDatePolicy.canEdit(
      normalizedDate,
      now: currentDeviceTime,
    )) {
      return;
    }

    state = normalizedDate;
  }

  void previousDay() {
    selectDate(state.subtract(const Duration(days: 1)));
  }

  void nextDay() {
    selectDate(state.add(const Duration(days: 1)));
  }

  void today() {
    selectDate(currentDeviceTime);
  }
}

final readingBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final readingItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  ref.watch(readingBootstrapProvider);
  final date = ref.watch(selectedReadingDateProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.reading, forDate: date);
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
