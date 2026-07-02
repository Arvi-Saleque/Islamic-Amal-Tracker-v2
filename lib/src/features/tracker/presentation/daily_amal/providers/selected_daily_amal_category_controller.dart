import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'selected_daily_amal_date_controller.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/database/database_provider.dart';
import '../../../../reminders/data/reminder_repository.dart';
import '../../../data/tracker_repository.dart';

final dailyAmalBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final dailyAmalItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  ref.watch(dailyAmalBootstrapProvider);
  final date = ref.watch(selectedDailyAmalDateProvider);
  return ref.watch(trackerRepositoryProvider).watchItems(
        TrackerSection.dailyAmal,
        forDate: date,
      );
});

final dailyAmalLogsProvider = StreamProvider<List<DailyAmalLog>>((ref) {
  ref.watch(dailyAmalBootstrapProvider);
  final date = ref.watch(selectedDailyAmalDateProvider);
  return ref.watch(trackerRepositoryProvider).watchDailyAmalLogsForDate(date);
});

final dailyAmalScreenCategoriesProvider = StreamProvider<List<TrackerCategory>>(
  (ref) {
    ref.watch(dailyAmalBootstrapProvider);
    return ref
        .watch(trackerRepositoryProvider)
        .watchCategories(TrackerSection.dailyAmal);
  },
);

final dailyAmalReminderRulesProvider = StreamProvider<List<ReminderRule>>((
  ref,
) {
  ref.watch(dailyAmalBootstrapProvider);
  final items =
      ref.watch(dailyAmalItemsProvider).whenOrNull(data: (value) => value) ??
      const <TrackerItem>[];

  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(
        targetType: ReminderTargetType.trackerItem,
        targetIds: [for (final item in items) item.id],
      );
});

final selectedDailyAmalCategoryProvider =
    NotifierProvider<SelectedDailyAmalCategoryController, String?>(
      SelectedDailyAmalCategoryController.new,
    );

class SelectedDailyAmalCategoryController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? categoryId) {
    state = categoryId;
  }
}
