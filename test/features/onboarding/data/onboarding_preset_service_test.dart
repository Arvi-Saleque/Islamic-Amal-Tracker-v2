import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/item_metadata_sync.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/data/onboarding_preset_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/presentation/models/onboarding_starter_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_amal_set.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/dhikr_per_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../../helpers/tracker_repository_test_factory.dart';

/// One preset (the template's regular amal plus Yasin and Waqiah), names in
/// the app language, no reminders and no pre-filled progress.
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

  test('adds the regular set, Yasin and Waqiah, each in its time', () async {
    await presetService.applyPreset(
      OnboardingStarterPreset.dhikrQuran,
      l10n: bn,
    );

    final amal = await trackerRepository.getItems(TrackerSection.dailyAmal);
    final slots = {for (final item in amal) item.title: item.routineSlot};
    expect(slots[bn.presetSurahYasin], 'after_fajr');
    expect(slots[bn.presetSurahWaqiah], 'after_maghrib');
    expect(slots[bn.presetReadSurahMulk], 'before_sleep');
    expect(slots[bn.presetDuhaPrayer], 'duha');
    expect(slots[bn.presetTahajjudTwoRakah], 'tahajjud');

    // "প্রতিবার" (2026-11-20): the preset's number is the count of each
    // time; the day's target is the sum over the item's times.
    final dhikr = await trackerRepository.getItems(TrackerSection.dhikr);
    double? perTime(TrackerItem item) {
      final stored = ItemMetadataSync.decode(
        item.metadataJson,
      )[dhikrPerTimeKey];
      return stored is num ? stored.toDouble() : item.targetValue;
    }

    final targets = {for (final item in dhikr) item.title: perTime(item)};
    expect(targets[bn.presetSubhanAllah], 33);
    expect(targets[bn.presetAllahummaAjirni], 7);
    expect(targets[bn.presetSubhanAllahiWaBihamdihi], 100);
    for (final item in dhikr) {
      final times = RoutineTimeKey.listFromValue(item.routineSlot).length;
      expect(
        item.targetValue,
        perTime(item)! * (times == 0 ? 1 : times),
        reason: item.title,
      );
    }

    // The old onboarding's hadith and tafsir are not part of it any more.
    final reading = await trackerRepository.getItems(TrackerSection.reading);
    expect(reading.map((item) => item.title), [bn.presetDailyQuran10Min]);
  });

  test('a template after onboarding adds nothing twice', () async {
    await presetService.applyPreset(
      OnboardingStarterPreset.dhikrQuran,
      l10n: bn,
    );
    final added = await RoutineAmalSetService(
      trackerRepository,
    ).apply(routineAmalSet(bn));
    expect(added, 0);
  });

  test('adds no reminders and no progress', () async {
    await presetService.applyPreset(
      OnboardingStarterPreset.dhikrQuran,
      l10n: bn,
    );

    final rules = await database.select(database.reminderRules).get();
    expect(rules.where((rule) => !rule.isCore), isEmpty);
    expect(await database.select(database.dhikrLogs).get(), isEmpty);
    expect(await database.select(database.readingLogs).get(), isEmpty);
    expect(await database.select(database.dailyAmalLogs).get(), isEmpty);
  });

  test('applying twice does not duplicate items', () async {
    await presetService.applyPreset(
      OnboardingStarterPreset.dhikrQuran,
      l10n: bn,
    );
    await presetService.applyPreset(
      OnboardingStarterPreset.dhikrQuran,
      l10n: bn,
    );

    final set = onboardingPresetItems(OnboardingStarterPreset.dhikrQuran, bn);
    for (final section in [
      TrackerSection.dhikr,
      TrackerSection.reading,
      TrackerSection.dailyAmal,
    ]) {
      expect(
        await trackerRepository.getItems(section),
        hasLength(set.where((item) => item.section == section).length),
        reason: section.value,
      );
    }
  });

  test('the preview list is exactly what gets created', () async {
    final preview = onboardingPresetItems(
      OnboardingStarterPreset.dhikrQuran,
      bn,
    );
    await presetService.applyPreset(
      OnboardingStarterPreset.dhikrQuran,
      l10n: bn,
    );

    final created = [
      ...await trackerRepository.getItems(TrackerSection.dhikr),
      ...await trackerRepository.getItems(TrackerSection.reading),
      ...await trackerRepository.getItems(TrackerSection.dailyAmal),
    ].map((item) => item.title).toSet();
    expect(created, preview.map((item) => item.title).toSet());
  });
}
