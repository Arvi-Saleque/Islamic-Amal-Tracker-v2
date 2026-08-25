import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/database/database_provider.dart';
import '../../../../../core/utils/app_date_utils.dart';
import '../../../../../core/utils/tracker_edit_date_policy.dart';
import '../../../../../shared/providers/rollover_aware_date_controller.dart';
import '../../../../reminders/data/reminder_repository.dart';
import '../../../data/tracker_repository.dart';

final selectedDhikrDateProvider =
    NotifierProvider<SelectedDhikrDateController, DateTime>(
      SelectedDhikrDateController.new,
    );

class SelectedDhikrDateController extends RolloverAwareDateController {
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

final dhikrBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final dhikrItemsProvider = StreamProvider.family<List<TrackerItem>, DateTime>((
  ref,
  date,
) {
  ref.watch(dhikrBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.dhikr, forDate: date);
});

final dhikrCategoriesProvider = StreamProvider<List<TrackerCategory>>((ref) {
  ref.watch(dhikrBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.dhikr);
});

final dhikrLogsProvider = StreamProvider.family<List<DhikrLog>, DateTime>((
  ref,
  rawDate,
) {
  ref.watch(dhikrBootstrapProvider);
  final date = AppDateUtils.dateOnly(rawDate);
  return ref.watch(trackerRepositoryProvider).watchDhikrLogsForDate(date);
});

final dhikrReminderRulesProvider = StreamProvider<List<ReminderRule>>((ref) {
  ref.watch(dhikrBootstrapProvider);
  final selectedDate = ref.watch(selectedDhikrDateProvider);
  final items =
      ref
          .watch(dhikrItemsProvider(selectedDate))
          .whenOrNull(data: (value) => value) ??
      const <TrackerItem>[];

  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(
        targetType: ReminderTargetType.trackerItem,
        targetIds: [for (final item in items) item.id],
      );
});
