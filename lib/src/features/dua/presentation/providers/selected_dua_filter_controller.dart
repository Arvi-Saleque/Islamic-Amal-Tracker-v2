import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/database_provider.dart';
import '../../../reminders/data/reminder_repository.dart';
import '../../data/dua_repository.dart';

const favoriteDuaFilterId = '__favorite_duas__';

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
    NotifierProvider<SelectedDuaFilterController, String?>(
      SelectedDuaFilterController.new,
    );

class SelectedDuaFilterController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? filterId) {
    state = filterId;
  }
}
