import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

const onboardingCompletedSettingKey = 'onboarding.completed';
const onboardingSetupModeSettingKey = 'onboarding.setup_mode';

final onboardingRepositoryProvider = Provider<OnboardingRepository>((ref) {
  return OnboardingRepository(database: ref.watch(appDatabaseProvider));
});

final onboardingCompletedProvider = StreamProvider<bool>((ref) {
  return ref.watch(onboardingRepositoryProvider).watchCompleted();
});

class OnboardingRepository {
  OnboardingRepository({required AppDatabase database}) : _database = database;

  final AppDatabase _database;

  Stream<bool> watchCompleted() {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(onboardingCompletedSettingKey));

    return query.watchSingleOrNull().map((setting) => setting?.value == 'true');
  }

  Future<void> setCompleted(bool completed) {
    return _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: onboardingCompletedSettingKey,
            value: completed ? 'true' : 'false',
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
  }

  Future<void> setSetupMode(String setupMode) {
    return _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: onboardingSetupModeSettingKey,
            value: setupMode,
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
  }

  Future<void> reset() => setCompleted(false);
}
