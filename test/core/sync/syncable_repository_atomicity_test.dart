import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/kaza_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_category_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/prayer_repository_test_factory.dart';
import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  group('syncable repository write atomicity', () {
    late AppDatabase database;
    late SyncOutboxDao outboxDao;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      outboxDao = SyncOutboxDao(database);
      await database.seedInitialData();
    });

    tearDown(() async {
      await database.close();
    });

    Future<void> clearOutbox() => database.delete(database.syncOutbox).go();

    test(
      'settings update rolls back existing row when outbox enqueue fails',
      () async {
        final createdAt = DateTime.utc(2026, 5, 1, 8);
        final updatedAt = DateTime.utc(2026, 5, 2, 9);
        await database
            .into(database.appSettings)
            .insert(
              AppSetting(
                key: 'app.week_start',
                value: 'iam_light',
                remoteId: '11111111-1111-4111-8111-111111111111',
                userId: null,
                syncStatus: SyncRecordStatuses.synced,
                createdAt: createdAt,
                updatedAt: updatedAt,
                version: 4,
                sourceDeviceId: 'seed-device',
              ),
            );
        final before = await database.select(database.appSettings).getSingle();

        final repository = _buildSettingsRepository(
          database,
          _ThrowingSyncOutboxWriter(outboxDao),
        );

        await expectLater(
          repository.setSettingValue('app.week_start', 'iam_dark'),
          throwsStateError,
        );

        final row = await database.select(database.appSettings).getSingle();
        expect(row.value, 'iam_light');
        expect(row.syncStatus, SyncRecordStatuses.synced);
        expect(row.updatedAt, before.updatedAt);
        expect(row.version, 4);
        expect(row.sourceDeviceId, 'seed-device');
        expect(await outboxDao.getPendingOperations(), isEmpty);
      },
    );

    test(
      'prayer update rolls back existing prayer log when outbox enqueue fails',
      () async {
        final date = DateTime(2026, 5, 16);
        final normalRepository = buildTestPrayerRepository(
          database: database,
          outboxWriter: SyncOutboxWriter(outboxDao),
        );
        await normalRepository.ensurePrayerLogsForDate(date);
        await clearOutbox();
        final before = (await database.select(database.prayerLogs).get())
            .singleWhere((log) => log.prayerName == PrayerName.fajr.value);
        final failingRepository = buildTestPrayerRepository(
          database: database,
          outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
        );

        await expectLater(
          failingRepository.updateFardStatus(
            prayerLogId: before.id,
            fardStatus: FardStatus.prayed,
            punctualityStatus: PunctualityStatus.onTime,
            jamaatStatus: JamaatStatus.congregation,
          ),
          throwsStateError,
        );

        final after = (await database.select(database.prayerLogs).get())
            .singleWhere((log) => log.id == before.id);
        expect(after.fardStatus, before.fardStatus);
        expect(after.punctualityStatus, before.punctualityStatus);
        expect(after.jamaatStatus, before.jamaatStatus);
        expect(after.completedAt, before.completedAt);
        expect(after.updatedAt, before.updatedAt);
        expect(after.version, before.version);
        expect(await outboxDao.getPendingOperations(), isEmpty);
      },
    );

    test(
      'daily amal mark done rolls back log creation when outbox enqueue fails',
      () async {
        final normalRepository = buildTestTrackerRepository(
          database: database,
          outboxWriter: SyncOutboxWriter(outboxDao),
        );
        final category = (await normalRepository.getCategories(
          TrackerSection.dailyAmal,
        )).first;
        final itemId = await normalRepository.createTrackerItem(
          section: TrackerSection.dailyAmal,
          categoryId: category.id,
          title: 'Atomic daily amal',
          trackerType: TrackerType.boolean,
          iconKey: 'checklist',
          colorToken: 'amal',
        );
        await clearOutbox();
        final failingRepository = buildTestTrackerRepository(
          database: database,
          outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
        );

        await expectLater(
          failingRepository.setDailyAmalCompletion(
            trackerItemId: itemId,
            date: DateTime(2026, 5, 16),
            isCompleted: true,
          ),
          throwsStateError,
        );

        expect(await database.select(database.dailyAmalLogs).get(), isEmpty);
        expect(await outboxDao.getPendingOperations(), isEmpty);
      },
    );

    test(
      'dhikr increment rolls back log creation when outbox enqueue fails',
      () async {
        final normalRepository = buildTestTrackerRepository(
          database: database,
          outboxWriter: SyncOutboxWriter(outboxDao),
        );
        final category = (await normalRepository.getCategories(
          TrackerSection.dhikr,
        )).first;
        final itemId = await normalRepository.createTrackerItem(
          section: TrackerSection.dhikr,
          categoryId: category.id,
          title: 'Atomic dhikr',
          trackerType: TrackerType.counter,
          iconKey: 'beads',
          colorToken: 'dhikr',
        );
        await clearOutbox();
        final failingRepository = buildTestTrackerRepository(
          database: database,
          outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
        );

        await expectLater(
          failingRepository.addDhikrCount(
            trackerItemId: itemId,
            date: DateTime(2026, 5, 16),
            amount: 33,
          ),
          throwsStateError,
        );

        expect(await database.select(database.dhikrLogs).get(), isEmpty);
        expect(await outboxDao.getPendingOperations(), isEmpty);
      },
    );

    test(
      'reminder rule update rolls back and skips scheduling after enqueue fail',
      () async {
        final normalTrackerRepository = buildTestTrackerRepository(
          database: database,
          outboxWriter: SyncOutboxWriter(outboxDao),
        );
        final normalRepository = _buildReminderRepository(
          database,
          SyncOutboxWriter(outboxDao),
          trackerRepository: normalTrackerRepository,
        );
        final existing = await normalRepository.saveFixedTimeReminder(
          targetType: ReminderTargetType.custom,
          targetId: 'atomic-reminder',
          title: 'Original reminder',
          hour: 6,
          minute: 15,
        );
        await clearOutbox();
        final failingRepository = _buildReminderRepository(
          database,
          _ThrowingSyncOutboxWriter(outboxDao),
          trackerRepository: buildTestTrackerRepository(
            database: database,
            outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
          ),
        );
        var schedulingSideEffectRan = false;

        Future<void> updateThenSchedule() async {
          await failingRepository.saveFixedTimeReminder(
            targetType: ReminderTargetType.custom,
            targetId: 'atomic-reminder',
            title: 'Changed reminder',
            hour: 8,
            minute: 45,
          );
          schedulingSideEffectRan = true;
        }

        await expectLater(updateThenSchedule(), throwsStateError);

        final after = (await database.select(database.reminderRules).get())
            .singleWhere((rule) => rule.id == existing.id);
        expect(after.title, existing.title);
        expect(after.hour, existing.hour);
        expect(after.minute, existing.minute);
        expect(after.updatedAt, existing.updatedAt);
        expect(after.version, existing.version);
        expect(schedulingSideEffectRan, isFalse);
        expect(await outboxDao.getPendingOperations(), isEmpty);
      },
    );

    test(
      'reminder category create rolls back when outbox enqueue fails',
      () async {
        final repository = _buildReminderCategoryRepository(
          database,
          _ThrowingSyncOutboxWriter(outboxDao),
        );

        await expectLater(
          repository.createReminderCategory(
            name: 'Atomic reminder category',
            iconKey: 'alarm',
            colorToken: 'reminder',
          ),
          throwsStateError,
        );

        expect(
          await database.select(database.reminderCategories).get(),
          isEmpty,
        );
        expect(await outboxDao.getPendingOperations(), isEmpty);
      },
    );

    test(
      'kaza completion rolls back log and tracker when second enqueue fails',
      () async {
        final normalRepository = _buildKazaRepository(
          database,
          SyncOutboxWriter(outboxDao),
        );
        await normalRepository.ensureKazaTrackersExist();
        await normalRepository.setPendingCount(
          prayerName: PrayerName.maghrib.value,
          count: 2,
        );
        await clearOutbox();
        final before = (await database.select(database.kazaTrackers).get())
            .singleWhere(
              (tracker) => tracker.prayerName == PrayerName.maghrib.value,
            );
        final failingRepository = _buildKazaRepository(
          database,
          _ThrowOnTableUpsertOutboxWriter(
            outboxDao,
            tableName: SyncTableNames.kazaTrackers,
          ),
        );

        await expectLater(
          failingRepository.incrementKaza(
            prayerName: PrayerName.maghrib.value,
            date: DateTime(2026, 5, 16),
          ),
          throwsStateError,
        );

        final after = (await database.select(database.kazaTrackers).get())
            .singleWhere((tracker) => tracker.id == before.id);
        expect(await database.select(database.kazaLogs).get(), isEmpty);
        expect(after.pendingCount, before.pendingCount);
        expect(after.completedCount, before.completedCount);
        expect(after.updatedAt, before.updatedAt);
        expect(after.version, before.version);
        expect(await outboxDao.getPendingOperations(), isEmpty);
      },
    );
  });
}

SettingsRepository _buildSettingsRepository(
  AppDatabase database,
  SyncOutboxWriter outboxWriter,
) {
  return SettingsRepository(
    database: database,
    outboxWriter: outboxWriter,
    deviceIdService: _buildDeviceIdService(database),
  );
}

ReminderRepository _buildReminderRepository(
  AppDatabase database,
  SyncOutboxWriter outboxWriter, {
  required TrackerRepository trackerRepository,
}) {
  return ReminderRepository(
    database: database,
    idGenerator: IdGenerator(),
    trackerRepository: trackerRepository,
    outboxWriter: outboxWriter,
    deviceIdService: _buildDeviceIdService(database),
  );
}

ReminderCategoryRepository _buildReminderCategoryRepository(
  AppDatabase database,
  SyncOutboxWriter outboxWriter,
) {
  return ReminderCategoryRepository(
    database: database,
    idGenerator: IdGenerator(),
    outboxWriter: outboxWriter,
    deviceIdService: _buildDeviceIdService(database),
  );
}

KazaRepository _buildKazaRepository(
  AppDatabase database,
  SyncOutboxWriter outboxWriter,
) {
  return KazaRepository(
    database: database,
    idGenerator: IdGenerator(),
    outboxWriter: outboxWriter,
    deviceIdService: _buildDeviceIdService(database),
  );
}

SyncDeviceIdService _buildDeviceIdService(AppDatabase database) {
  return SyncDeviceIdService(
    SyncMetadataDao(database),
    localStore: MemorySyncDeviceIdLocalStore(),
  );
}

class _ThrowingSyncOutboxWriter extends SyncOutboxWriter {
  const _ThrowingSyncOutboxWriter(super.outboxDao);

  @override
  Future<void> enqueueUpsert({
    required String tableName,
    required String recordRemoteId,
    required Map<String, dynamic> payloadJson,
    required int baseVersion,
  }) async {
    throw StateError('forced outbox failure');
  }

  @override
  Future<void> enqueueDelete({
    required String tableName,
    required String recordRemoteId,
    required int baseVersion,
    Map<String, dynamic>? payloadJson,
  }) async {
    throw StateError('forced outbox failure');
  }
}

class _ThrowOnTableUpsertOutboxWriter extends SyncOutboxWriter {
  const _ThrowOnTableUpsertOutboxWriter(
    super.outboxDao, {
    required this.tableName,
  });

  final String tableName;

  @override
  Future<void> enqueueUpsert({
    required String tableName,
    required String recordRemoteId,
    required Map<String, dynamic> payloadJson,
    required int baseVersion,
  }) {
    if (tableName == this.tableName) {
      throw StateError('forced $tableName outbox failure');
    }

    return super.enqueueUpsert(
      tableName: tableName,
      recordRemoteId: recordRemoteId,
      payloadJson: payloadJson,
      baseVersion: baseVersion,
    );
  }
}
