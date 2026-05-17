part of '../dua_screen.dart';

const _favoriteFilterId = '__favorite_duas__';

final duaBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final duaCategoriesProvider = StreamProvider<List<DuaCategory>>((ref) {
  ref.watch(duaBootstrapProvider);
  return ref.watch(duaRepositoryProvider).watchCategories();
});

final duaEntriesProvider = StreamProvider<List<DuaEntry>>((ref) {
  ref.watch(duaBootstrapProvider);
  return ref.watch(duaRepositoryProvider).watchEntries();
});

final duaStatesProvider = StreamProvider<List<DuaUserState>>((ref) {
  ref.watch(duaBootstrapProvider);
  return ref.watch(duaRepositoryProvider).watchUserStates();
});

final duaReminderRulesProvider = StreamProvider<List<ReminderRule>>((ref) {
  ref.watch(duaBootstrapProvider);
  final entries =
      ref.watch(duaEntriesProvider).whenOrNull(data: (value) => value) ??
      const <DuaEntry>[];

  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(
        targetType: ReminderTargetType.duaEntry,
        targetIds: [for (final entry in entries) entry.id],
      );
});

final selectedDuaFilterProvider =
    NotifierProvider<_SelectedDuaFilterController, String?>(
      _SelectedDuaFilterController.new,
    );

class _SelectedDuaFilterController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? filterId) {
    state = filterId;
  }
}
