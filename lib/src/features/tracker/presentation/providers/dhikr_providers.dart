part of '../dhikr_screen.dart';

final selectedDhikrDateProvider =
    NotifierProvider<_SelectedDhikrDateController, DateTime>(
      _SelectedDhikrDateController.new,
    );

class _SelectedDhikrDateController extends Notifier<DateTime> {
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

final selectedDhikrItemIdProvider =
    NotifierProvider<_SelectedDhikrItemController, String?>(
      _SelectedDhikrItemController.new,
    );

class _SelectedDhikrItemController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String itemId) {
    state = itemId;
  }
}

final dhikrBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final dhikrItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  ref.watch(dhikrBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchItems(TrackerSection.dhikr);
});

final dhikrCategoriesProvider = StreamProvider<List<TrackerCategory>>((ref) {
  ref.watch(dhikrBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.dhikr);
});

final dhikrLogsProvider = StreamProvider.family<List<DhikrLog>, DateTime>((
  ref,
  date,
) {
  ref.watch(dhikrBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchDhikrLogsForDate(date);
});

final dhikrReminderRulesProvider = StreamProvider<List<ReminderRule>>((ref) {
  ref.watch(dhikrBootstrapProvider);
  final items =
      ref.watch(dhikrItemsProvider).whenOrNull(data: (value) => value) ??
      const <TrackerItem>[];

  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(
        targetType: ReminderTargetType.trackerItem,
        targetIds: [for (final item in items) item.id],
      );
});
