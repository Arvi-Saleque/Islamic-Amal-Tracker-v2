import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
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
  late ReminderRepository reminderRepository;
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

    reminderRepository = ReminderRepository(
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

  test('applyPreset for balanced starter preset works without errors', () async {
    // Run the applyPreset function
    await presetService.applyPreset(OnboardingStarterPreset.balanced);

    // Fetch items
    final items = await trackerRepository.getItems(TrackerSection.dailyAmal);
    
    // Expect 8 daily amals to be created (6 everyday amals + 2 default Masnun Duas)
    expect(items.length, 8);

    // Check if the titles are correct
    final titles = items.map((i) => i.title).toList();
    expect(titles.contains('use miswak'), true);
    expect(titles.contains('read surah mulk'), true);
    expect(titles.contains('make dua for parents'), true);
    expect(titles.contains('two rakah nafl'), true);
    expect(titles.contains('read one page quran'), true);
    expect(titles.contains('listen to quran recitation'), true);

    // Check if routine slots are set correctly
    final miswak = items.firstWhere((i) => i.title == 'use miswak');
    expect(miswak.routineSlot, 'after_fajr,after_asr,after_maghrib,after_isha');

    // Check if the initial completions for miswak and dua for parents are logged
    final logs = await database.select(database.dailyAmalLogs).get();
    final duaParents = items.firstWhere((i) => i.title == 'make dua for parents');
    expect(logs.any((l) => l.trackerItemId == miswak.id && l.completedValue == 1.0), true);
    expect(logs.any((l) => l.trackerItemId == duaParents.id && l.completedValue == 1.0), true);

    // Check if reminder rules are created
    final rules = await database.select(database.reminderRules).get();
    final surahMulk = items.firstWhere((i) => i.title == 'read surah mulk');
    final twoRakahNafl = items.firstWhere((i) => i.title == 'two rakah nafl');
    expect(rules.any((r) => r.targetId == surahMulk.id && r.deliveryMode == DeliveryMode.silentNotification.value), true);
    expect(rules.any((r) => r.targetId == twoRakahNafl.id && r.deliveryMode == DeliveryMode.silentNotification.value), true);

    // Check if Dhikr items are created
    final dhikrItems = await trackerRepository.getItems(TrackerSection.dhikr);
    final istighfar = dhikrItems.firstWhere((i) => i.title == 'Istighfar');
    final durood = dhikrItems.firstWhere((i) => i.title == 'Durood');
    final morningDhikr = dhikrItems.firstWhere((i) => i.title == 'Morning dhikr');
    final eveningDhikr = dhikrItems.firstWhere((i) => i.title == 'Evening dhikr');

    expect(istighfar.routineSlot, 'after_fajr,after_maghrib');
    expect(durood.routineSlot, 'after_isha');
    expect(morningDhikr.routineSlot, 'after_fajr');
    expect(eveningDhikr.routineSlot, 'after_asr');

    // Check if initial counts are logged
    final dhikrLogs = await database.select(database.dhikrLogs).get();
    expect(dhikrLogs.any((l) => l.trackerItemId == istighfar.id && l.completedCount == 70), true);
    expect(dhikrLogs.any((l) => l.trackerItemId == durood.id && l.completedCount == 30), true);

    // Check if reminders are created for Morning & Evening Dhikr
    expect(rules.any((r) => r.targetId == morningDhikr.id && r.deliveryMode == DeliveryMode.silentNotification.value), true);
    expect(rules.any((r) => r.targetId == eveningDhikr.id && r.deliveryMode == DeliveryMode.silentNotification.value), true);

    // Check if Reading items are created
    final readingItems = await trackerRepository.getItems(TrackerSection.reading);
    final quranReading = readingItems.firstWhere((i) => i.title == 'Quran 10 minutes');
    final hadithReading = readingItems.firstWhere((i) => i.title == 'Hadith 1-2');
    final tafsirReading = readingItems.firstWhere((i) => i.title == 'Tafsir 10 minutes');

    expect(quranReading.routineSlot, 'after_fajr');
    expect(hadithReading.routineSlot, 'after_asr');
    expect(tafsirReading.routineSlot, 'before_sleep');

    // Check if initial reading progress is logged
    final readingLogs = await database.select(database.readingLogs).get();
    expect(readingLogs.any((l) => l.trackerItemId == quranReading.id && l.completedValue == 5.0), true);
    expect(readingLogs.any((l) => l.trackerItemId == tafsirReading.id && l.completedValue == 10.0), true);

    // Check if reminders are created for Reading items
    expect(rules.any((r) => r.targetId == quranReading.id && r.deliveryMode == DeliveryMode.silentNotification.value), true);
    expect(rules.any((r) => r.targetId == hadithReading.id && r.deliveryMode == DeliveryMode.silentNotification.value), true);
    expect(rules.any((r) => r.targetId == tafsirReading.id && r.deliveryMode == DeliveryMode.silentNotification.value), true);

    // Check if default Masnun Duas are added to routines
    final allAmals = await trackerRepository.getItems(TrackerSection.dailyAmal);
    final morningEveningDua = allAmals.firstWhere((i) {
      final meta = jsonDecode(i.metadataJson ?? '{}');
      return meta['duaId'] == 'masnun_dua_03_morning_evening';
    });
    final saveFromHellDua = allAmals.firstWhere((i) {
      final meta = jsonDecode(i.metadataJson ?? '{}');
      return meta['duaId'] == 'masnun_dua_04_save_from_hell';
    });

    expect(morningEveningDua.routineSlot, 'after_fajr');
    expect(saveFromHellDua.routineSlot, 'after_maghrib');
  });
}
