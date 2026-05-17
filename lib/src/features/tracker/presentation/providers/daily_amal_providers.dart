part of '../daily_amal_screen.dart';

final dailyAmalBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final dailyAmalItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  ref.watch(dailyAmalBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.dailyAmal);
});

final dailyAmalLogsProvider = StreamProvider<List<DailyAmalLog>>((ref) {
  ref.watch(dailyAmalBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchDailyAmalLogsForDate(DateTime.now());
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
    NotifierProvider<_SelectedDailyAmalCategoryController, String?>(
      _SelectedDailyAmalCategoryController.new,
    );

class _SelectedDailyAmalCategoryController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? categoryId) {
    state = categoryId;
  }
}
