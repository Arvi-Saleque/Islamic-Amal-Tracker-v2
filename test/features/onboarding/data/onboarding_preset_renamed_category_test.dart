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

  test(
    'renamed default category keeps its identity across preset replays',
    () async {
      const categoryId = 'category_daily_amal_quran';
      const renamedCategory = 'My Quran';

      await trackerRepository.updateCategory(
        categoryId: categoryId,
        name: renamedCategory,
        iconKey: 'menu_book',
        colorToken: 'amal',
      );
      final existingYasinId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'সূরা ইয়াসিন',
        trackerType: TrackerType.boolean,
        iconKey: 'menu_book',
        colorToken: 'amal',
      );

      await presetService.applyPreset(
        OnboardingStarterPreset.dhikrQuran,
        l10n: bn,
      );
      final categoryCount = (await trackerRepository.getCategories(
        TrackerSection.dailyAmal,
      )).length;
      await presetService.applyPreset(
        OnboardingStarterPreset.dhikrQuran,
        l10n: bn,
      );

      final categories = await trackerRepository.getCategories(
        TrackerSection.dailyAmal,
      );
      final renamed = categories.singleWhere(
        (category) => category.id == categoryId,
      );
      final items = await trackerRepository.getItems(TrackerSection.dailyAmal);
      final yasinItems = items.where((item) => item.title == 'সূরা ইয়াসিন');

      expect(categories, hasLength(categoryCount));
      expect(renamed.name, renamedCategory);
      expect(categories.where((category) => category.name == 'Quran'), isEmpty);
      expect(yasinItems, hasLength(1));
      expect(yasinItems.single.id, existingYasinId);
      // Every surah of the set goes into the renamed Quran category.
      for (final title in [
        bn.presetSurahWaqiah,
        bn.presetReadSurahMulk,
        bn.presetAyatulKursi,
        bn.presetBaqarahLastTwo,
        bn.presetSurahSajdah,
      ]) {
        final item = items.singleWhere((item) => item.title == title);
        expect(item.categoryId, categoryId, reason: title);
      }
    },
  );
}
