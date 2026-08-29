import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/data/onboarding_preset_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/presentation/models/onboarding_starter_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late TrackerRepository trackerRepository;
  late OnboardingPresetService presetService;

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
    final reminderRepository = ReminderRepository(
      database: database,
      idGenerator: idGenerator,
      trackerRepository: trackerRepository,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    presetService = OnboardingPresetService(
      trackerRepository: trackerRepository,
      reminderRepository: reminderRepository,
    );

    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'renamed default category keeps its identity across preset replays',
    () async {
      const categoryId = 'category_daily_amal_nafl_prayer';
      const renamedCategory = 'My Extra Prayers';

      await trackerRepository.updateCategory(
        categoryId: categoryId,
        name: renamedCategory,
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      final existingWitrId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Witr',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      await presetService.applyPreset(OnboardingStarterPreset.prayerFocused);
      await presetService.applyPreset(OnboardingStarterPreset.prayerFocused);

      final categories = await trackerRepository.getCategories(
        TrackerSection.dailyAmal,
      );
      final renamed = categories.singleWhere(
        (category) => category.id == categoryId,
      );
      final items = await trackerRepository.getItems(TrackerSection.dailyAmal);
      final witrItems = items.where(
        (item) => item.title.toLowerCase() == 'witr',
      );

      expect(categories, hasLength(9));
      expect(renamed.name, renamedCategory);
      expect(
        categories.where((category) => category.name == 'Nafl Prayer'),
        isEmpty,
      );
      expect(items, hasLength(3));
      expect(witrItems, hasLength(1));
      expect(witrItems.single.id, existingWitrId);
      expect(items.every((item) => item.categoryId == categoryId), isTrue);
    },
  );
}
