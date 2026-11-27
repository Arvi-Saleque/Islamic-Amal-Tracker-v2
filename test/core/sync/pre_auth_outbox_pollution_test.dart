import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/restore/application/bootstrap_restore_gate.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/local_data_adoption_service.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_write_identity.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  const userId = '123e4567-e89b-42d3-a456-426614174099';

  late AppDatabase database;
  late SyncMetadataDao metadataDao;
  late SyncOutboxDao outboxDao;
  late SyncOutboxWriter outboxWriter;
  late SyncDeviceIdService deviceIdService;
  late SettingsRepository settingsRepository;
  late PrayerRepository prayerRepository;
  late ReminderRepository reminderRepository;
  late TrackerRepository trackerRepository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    metadataDao = SyncMetadataDao(database);
    outboxDao = SyncOutboxDao(database);
    outboxWriter = SyncOutboxWriter(outboxDao);
    deviceIdService = SyncDeviceIdService(
      metadataDao,
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    settingsRepository = SettingsRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
      currentUserIdReader: () =>
          metadataDao.getValue(SyncMetadataKeys.currentUserId),
    );
    prayerRepository = PrayerRepository(
      database: database,
      idGenerator: IdGenerator(),
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
      currentUserIdReader: () =>
          metadataDao.getValue(SyncMetadataKeys.currentUserId),
    );
    trackerRepository = buildTestTrackerRepository(
      database: database,
      idGenerator: IdGenerator(),
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
      requireAttachedUserForSync: true,
    );
    reminderRepository = ReminderRepository(
      database: database,
      idGenerator: IdGenerator(),
      trackerRepository: trackerRepository,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
      currentUserIdReader: () =>
          metadataDao.getValue(SyncMetadataKeys.currentUserId),
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> adopt(String signedInUserId) async {
    final adoptionService = LocalDataAdoptionService(
      database: database,
      metadataRepository: SyncMetadataRepository(metadataDao, deviceIdService),
      outboxWriter: outboxWriter,
    );
    await adoptionService.adoptLocalData(signedInUserId);
  }

  test('fresh startup before login creates zero pending outbox rows', () async {
    await database.seedInitialData();
    await settingsRepository.setSettingValue(
      'onboarding.completed',
      'true',
      intent: SyncWriteIntent.systemGenerated,
    );
    await prayerRepository.ensurePrayerLogsForDate(DateTime(2026, 6, 3));
    await reminderRepository.ensureCoreReminderRules(_coreReminderDefinitions);

    expect(await outboxDao.countPendingOperations(), 0);
    expect(await metadataDao.getValue(SyncMetadataKeys.currentUserId), isNull);

    final settings = await database.select(database.appSettings).get();
    final prayerLogs = await database.select(database.prayerLogs).get();
    final reminderRules = await database.select(database.reminderRules).get();

    expect(settings, isNotEmpty);
    expect(prayerLogs, hasLength(5));
    expect(reminderRules, isNotEmpty);
    expect(settings.every((row) => row.sourceDeviceId == null), isTrue);
    expect(prayerLogs.every((row) => row.sourceDeviceId == null), isTrue);
    expect(reminderRules.every((row) => row.sourceDeviceId == null), isTrue);
  });

  test('app_settings write before login does not enqueue outbox', () async {
    await settingsRepository.setSettingValue('app.week_start', 'iam_dark');

    final setting = await (database.select(
      database.appSettings,
    )..where((row) => row.key.equals('app.week_start'))).getSingle();

    expect(setting.syncStatus, SyncRecordStatuses.localOnly);
    expect(setting.userId, isNull);
    expect(setting.sourceDeviceId, isNotNull);
    expect(await outboxDao.countPendingOperations(), 0);

    await adopt(userId);
    final adopted = await (database.select(
      database.appSettings,
    )..where((row) => row.key.equals('app.week_start'))).getSingle();

    expect(adopted.userId, userId);
  });

  test('prayer log placeholders before login do not enqueue outbox', () async {
    await database.seedInitialData();
    await prayerRepository.ensurePrayerLogsForDate(DateTime(2026, 6, 3));

    final logs = await database.select(database.prayerLogs).get();

    expect(logs, hasLength(5));
    expect(
      logs.every((row) => row.syncStatus == SyncRecordStatuses.localOnly),
      isTrue,
    );
    expect(logs.every((row) => row.userId == null), isTrue);
    expect(logs.every((row) => row.sourceDeviceId == null), isTrue);
    expect(await outboxDao.countPendingOperations(), 0);
  });

  test(
    'core reminder verification before login does not enqueue outbox',
    () async {
      await reminderRepository.ensureCoreReminderRules(
        _coreReminderDefinitions,
      );

      final rules = await database.select(database.reminderRules).get();

      expect(rules, isNotEmpty);
      expect(
        rules.every((row) => row.syncStatus == SyncRecordStatuses.localOnly),
        isTrue,
      );
      expect(rules.every((row) => row.userId == null), isTrue);
      expect(rules.every((row) => row.sourceDeviceId == null), isTrue);
      expect(await outboxDao.countPendingOperations(), 0);
    },
  );

  test(
    'local-only startup rows that are not in significant tables do not block bootstrap after adoption',
    () async {
      await database.seedInitialData();
      await settingsRepository.setSettingValue(
        'onboarding.completed',
        'true',
        intent: SyncWriteIntent.systemGenerated,
      );

      final adoptionService = LocalDataAdoptionService(
        database: database,
        metadataRepository: SyncMetadataRepository(
          metadataDao,
          deviceIdService,
        ),
        outboxWriter: outboxWriter,
      );
      await adoptionService.adoptLocalData(userId);

      final gate = BootstrapRestoreGate(
        database: database,
        metadataDao: metadataDao,
      );
      final decision = await gate.evaluate(signedInUserId: userId);

      // After adoption, syncable rows are owned by this account and pending
      // upload. Bootstrap restore must not overwrite that local pending state;
      // the account should continue through the normal pull path instead.
      expect(await outboxDao.countPendingOperations(), greaterThan(0));
      expect(
        decision.state,
        BootstrapRestoreEligibilityState.sameUserNeedsNormalPull,
      );
      expect(decision.shouldRunBootstrapRestore, isFalse);
    },
  );

  test(
    'user-created tracker category before login is local-only adoptable',
    () async {
      final categoryId = await trackerRepository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Pre-login category',
        iconKey: 'star',
        colorToken: 'amal',
      );

      final category = await (database.select(
        database.trackerCategories,
      )..where((row) => row.id.equals(categoryId))).getSingle();

      expect(category.syncStatus, SyncRecordStatuses.localOnly);
      expect(category.userId, isNull);
      expect(category.sourceDeviceId, isNotNull);
      expect(await outboxDao.countPendingOperations(), 0);

      await adopt(userId);
      final adopted = await (database.select(
        database.trackerCategories,
      )..where((row) => row.id.equals(categoryId))).getSingle();

      expect(adopted.userId, userId);
    },
  );

  test(
    'user-created tracker item before login is local-only adoptable',
    () async {
      final categoryId = await trackerRepository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Pre-login category',
        iconKey: 'star',
        colorToken: 'amal',
      );
      final itemId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Pre-login item',
        trackerType: TrackerType.boolean,
        iconKey: 'check',
        colorToken: 'amal',
      );

      final item = await (database.select(
        database.trackerItems,
      )..where((row) => row.id.equals(itemId))).getSingle();

      expect(item.syncStatus, SyncRecordStatuses.localOnly);
      expect(item.userId, isNull);
      expect(item.sourceDeviceId, isNotNull);
      expect(await outboxDao.countPendingOperations(), 0);

      await adopt(userId);
      final adopted = await (database.select(
        database.trackerItems,
      )..where((row) => row.id.equals(itemId))).getSingle();

      expect(adopted.userId, userId);
    },
  );

  test('user-created reminder before login is local-only adoptable', () async {
    final rule = await reminderRepository.saveFixedTimeReminder(
      targetType: ReminderTargetType.custom,
      targetId: 'pre_login_custom',
      title: 'Pre-login reminder',
      hour: 9,
      minute: 30,
    );

    expect(rule.syncStatus, SyncRecordStatuses.localOnly);
    expect(rule.userId, isNull);
    expect(rule.sourceDeviceId, isNotNull);
    expect(await outboxDao.countPendingOperations(), 0);

    await adopt(userId);
    final adopted = await (database.select(
      database.reminderRules,
    )..where((row) => row.id.equals(rule.id))).getSingle();

    expect(adopted.userId, userId);
  });

  test('real user edit after login still enqueues outbox', () async {
    await metadataDao.setValue(SyncMetadataKeys.currentUserId, userId);

    await settingsRepository.setSettingValue('app.week_start', 'iam_dark');

    final setting = await (database.select(
      database.appSettings,
    )..where((row) => row.key.equals('app.week_start'))).getSingle();
    final operation = (await outboxDao.getPendingOperations()).single;

    expect(setting.userId, userId);
    expect(setting.syncStatus, SyncRecordStatuses.pending);
    expect(setting.sourceDeviceId, isNotNull);
    expect(operation.recordTableName, 'app_settings');
    expect(operation.operationType, SyncOperationTypes.upsert);
  });
}

const _coreReminderDefinitions = [
  ReminderCoreDefinition(
    id: 'core_prayer_fajr',
    targetType: 'prayer',
    targetId: 'fajr',
    title: 'Fajr Prayer',
    titleKey: 'core_reminder_fajr',
    scheduleType: 'after_prayer_start',
    prayerName: 'fajr',
    offsetMinutes: 30,
    deliveryMode: 'gentle_beep',
  ),
  ReminderCoreDefinition(
    id: 'core_night_amal',
    targetType: 'custom',
    targetId: 'night_amal',
    title: 'Night Amal Tracker',
    titleKey: 'core_reminder_night_amal',
    scheduleType: 'fixed_time',
    fixedTimeMinutes: 22 * 60,
    hour: 22,
    minute: 0,
    deliveryMode: 'silent_notification',
  ),
];
