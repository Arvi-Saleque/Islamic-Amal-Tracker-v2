import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/database/database_provider.dart';
import '../../../../../core/utils/app_date_utils.dart';
import '../../../../../core/utils/tracker_edit_date_policy.dart';
import '../../../../../shared/providers/rollover_aware_date_controller.dart';
import '../../../../reminders/data/reminder_repository.dart';
import '../../../data/tracker_repository.dart';

final selectedReflectionDateProvider =
    NotifierProvider<SelectedReflectionDateController, DateTime>(
      SelectedReflectionDateController.new,
    );

class SelectedReflectionDateController extends RolloverAwareDateController {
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

final reflectionBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final reflectionItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  ref.watch(reflectionBootstrapProvider);
  final date = ref.watch(selectedReflectionDateProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.gunah, forDate: date);
});

final reflectionCategoriesProvider = StreamProvider<List<TrackerCategory>>((
  ref,
) {
  ref.watch(reflectionBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.gunah);
});

final reflectionLogsProvider = StreamProvider.family<List<GunahLog>, DateTime>((
  ref,
  date,
) {
  ref.watch(reflectionBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchGunahLogsForDate(date);
});

final reflectionReminderRulesProvider = StreamProvider<List<ReminderRule>>((
  ref,
) {
  ref.watch(reflectionBootstrapProvider);
  final items =
      ref.watch(reflectionItemsProvider).whenOrNull(data: (value) => value) ??
      const <TrackerItem>[];

  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(
        targetType: ReminderTargetType.trackerItem,
        targetIds: [for (final item in items) item.id],
      );
});

final pendingSelfCorrectionsProvider = StreamProvider<List<GunahLog>>((ref) {
  ref.watch(reflectionBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchPendingSelfCorrections();
});

final selfCorrectionHistoryProvider = StreamProvider<List<GunahLog>>((ref) {
  ref.watch(reflectionBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchSelfCorrectionHistory();
});

final dailyReflectionHistoryProvider = StreamProvider<List<GunahLog>>((ref) {
  ref.watch(reflectionBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchDailyReflectionHistory();
});
