import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/sync/sync_write_identity.dart';
import '../../settings/data/settings_repository.dart';

const onboardingCompletedSettingKey = 'onboarding.completed';
const onboardingSetupModeSettingKey = 'onboarding.setup_mode';
const onboardingReplayActiveSettingKey = 'onboarding.replay.active';

final onboardingRepositoryProvider = Provider<OnboardingRepository>((ref) {
  return OnboardingRepository(
    database: ref.watch(appDatabaseProvider),
    settingsRepository: ref.watch(settingsRepositoryProvider),
  );
});

final onboardingCompletedProvider = StreamProvider<bool>((ref) {
  return ref.watch(onboardingRepositoryProvider).watchCompleted();
});

final onboardingReplayActiveProvider =
    NotifierProvider<OnboardingReplayController, bool>(
      OnboardingReplayController.new,
    );

class OnboardingReplayController extends Notifier<bool> {
  @override
  bool build() {
    return ref
            .watch(sharedPreferencesProvider)
            .getBool(onboardingReplayActiveSettingKey) ??
        false;
  }

  Future<void> setActive(bool active) async {
    final saved = await ref
        .read(sharedPreferencesProvider)
        .setBool(onboardingReplayActiveSettingKey, active);

    if (!saved) {
      throw StateError('Could not persist onboarding replay state.');
    }

    state = active;
  }
}

class OnboardingRepository {
  OnboardingRepository({
    required AppDatabase database,
    required SettingsRepository settingsRepository,
  }) : _database = database,
       _settingsRepository = settingsRepository;

  final AppDatabase _database;
  final SettingsRepository _settingsRepository;

  Stream<bool> watchCompleted() {
    final query = _database.select(_database.appSettings)
      ..where(
        (setting) =>
            setting.key.equals(onboardingCompletedSettingKey) &
            setting.deletedAt.isNull(),
      );

    return query.watchSingleOrNull().map((setting) => setting?.value == 'true');
  }

  Future<void> setCompleted(bool completed) {
    return _settingsRepository.setSettingValue(
      onboardingCompletedSettingKey,
      completed ? 'true' : 'false',
      intent: SyncWriteIntent.systemGenerated,
    );
  }

  Future<void> setSetupMode(String setupMode) {
    return _settingsRepository.setSettingValue(
      onboardingSetupModeSettingKey,
      setupMode,
    );
  }

  Future<void> reset() => setCompleted(false);
}
