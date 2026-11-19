import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/data/onboarding_preset_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/presentation/models/onboarding_starter_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../../helpers/tracker_repository_test_factory.dart';

/// One preset (dhikr, Quran, three surahs), names in the app language,
/// no reminders and no pre-filled progress.
void main() {
  late AppDatabase database;
  late TrackerRepository trackerRepository;
  late OnboardingPresetService presetService;
  final bn = lookupAppLocalizations(const Locale('bn'));

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final idGenerator = IdGenerator();
    final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    trackerRepository = buildTestTrackerRepository(
      database: database,
      idGenerator: idGenerator,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    presetService = OnboardingPresetService(
      trackerRepository: trackerRepository,
    );
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  test('adds the dhikr, reading and surah items in Bangla', () async {
    await presetService.applyPreset(OnboardingStarterPreset.dhikrQuran, l10n: bn);

    final dhikr = await trackerRepository.getItems(TrackerSection.dhikr);
    final targets = {for (final item in dhikr) item.title: item.targetValue};
    expect(targets, {
      'সুবহানাল্লাহ': 33,
      'আলহামদুলিল্লাহ': 33,
      'আল্লাহু আকবার': 34,
      'আস্তাগফিরুল্লাহ': 100,
      'দরুদ': 100,
    });

    final reading = await trackerRepository.getItems(TrackerSection.reading);
    expect(reading.map((item) => item.title).toSet(), {
      'কুরআন ১০ মিনিট',
      'হাদিস ১–২টি',
      'তাফসির ১০ মিনিট',
    });

    final surahs = await trackerRepository.getItems(TrackerSection.dailyAmal);
    final slots = {for (final item in surahs) item.title: item.routineSlot};
    expect(slots, {
      'সূরা ইয়াসিন': 'after_fajr',
      'সূরা ওয়াকিয়াহ': 'after_maghrib',
      'সূরা মুলক': 'before_sleep',
    });
  });

  test('adds no reminders and no progress', () async {
    await presetService.applyPreset(OnboardingStarterPreset.dhikrQuran, l10n: bn);

    final rules = await database.select(database.reminderRules).get();
    expect(rules.where((rule) => !rule.isCore), isEmpty);
    expect(await database.select(database.dhikrLogs).get(), isEmpty);
    expect(await database.select(database.readingLogs).get(), isEmpty);
    expect(await database.select(database.dailyAmalLogs).get(), isEmpty);
  });

  test('applying twice does not duplicate items', () async {
    await presetService.applyPreset(OnboardingStarterPreset.dhikrQuran, l10n: bn);
    await presetService.applyPreset(OnboardingStarterPreset.dhikrQuran, l10n: bn);

    expect(await trackerRepository.getItems(TrackerSection.dhikr), hasLength(5));
    expect(await trackerRepository.getItems(TrackerSection.reading), hasLength(3));
    expect(
      await trackerRepository.getItems(TrackerSection.dailyAmal),
      hasLength(3),
    );
  });

  test('the preview list is exactly what gets created', () async {
    final preview = onboardingPresetItems(OnboardingStarterPreset.dhikrQuran, bn);
    await presetService.applyPreset(OnboardingStarterPreset.dhikrQuran, l10n: bn);

    final created = [
      ...await trackerRepository.getItems(TrackerSection.dhikr),
      ...await trackerRepository.getItems(TrackerSection.reading),
      ...await trackerRepository.getItems(TrackerSection.dailyAmal),
    ].map((item) => item.title).toSet();
    expect(created, preview.map((item) => item.title).toSet());
  });
}
