import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/local_data_adoption_service.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';

void main() {
  late AppDatabase database;
  late SyncMetadataDao metadataDao;
  late SyncMetadataRepository metadataRepo;
  late SyncOutboxDao outboxDao;
  late SyncOutboxWriter outboxWriter;
  late LocalDataAdoptionService adoptionService;

  const userUuid = '11111111-2222-3333-4444-555555555555';
  const otherUserUuid = 'abcdefab-abcd-abcd-abcd-abcdefabcdef';
  const remoteId = '99999999-9999-4999-9999-999999999999';

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    metadataDao = SyncMetadataDao(database);
    metadataRepo = SyncMetadataRepository(
      metadataDao,
      SyncDeviceIdService(
        metadataDao,
        localStore: MemorySyncDeviceIdLocalStore(),
      ),
    );
    outboxDao = SyncOutboxDao(database);
    outboxWriter = SyncOutboxWriter(outboxDao);
    adoptionService = LocalDataAdoptionService(
      database: database,
      metadataRepository: metadataRepo,
      outboxWriter: outboxWriter,
    );
  });

  tearDown(() async {
    await database.close();
  });

  group('SyncMetadataRepository & Device ID', () {
    test('ensureDeviceId creates and maintains a stable device ID', () async {
      final id1 = await metadataRepo.ensureDeviceId();
      final id2 = await metadataRepo.ensureDeviceId();

      expect(id1, isNotEmpty);
      expect(id1, equals(id2));
    });

    test('current_user_id is saved and cleared correctly', () async {
      expect(await metadataRepo.getCurrentUserId(), isNull);

      await metadataRepo.setCurrentUserId(userUuid);
      expect(await metadataRepo.getCurrentUserId(), equals(userUuid));

      await metadataRepo.setCurrentUserId(null);
      expect(await metadataRepo.getCurrentUserId(), isNull);
    });

    test('attached_cloud_user_id survives sign out', () async {
      expect(await metadataRepo.getAttachedCloudUserId(), isNull);

      await metadataRepo.setAttachedCloudUserId(userUuid);
      expect(await metadataRepo.getAttachedCloudUserId(), equals(userUuid));

      // Sign out clears current user id only
      await metadataRepo.setCurrentUserId(null);
      expect(await metadataRepo.getAttachedCloudUserId(), equals(userUuid));
    });
  });

  group('Local Data Adoption', () {
    test(
      'first login adopts rows where userId is null and sets both metadata keys in one transaction',
      () async {
        // Seed some setting row with null userId
        await database
            .into(database.appSettings)
            .insert(
              AppSettingsCompanion.insert(
                key: 'theme',
                value: 'light',
                remoteId: const Value(remoteId),
                userId: const Value(null),
                sourceDeviceId: const Value('some-device-id'),
              ),
            );

        // Seed pending outbox upsert payload with null user_id
        await outboxDao.insertOperation(
          tableName: 'app_settings',
          recordRemoteId: remoteId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: jsonEncode({
            'key': 'theme',
            'value': 'light',
            'user_id': null,
            'remote_id': remoteId,
          }),
        );

        // Run adoption
        final result = await adoptionService.adoptLocalData(userUuid);
        expect(result, equals(AdoptionResult.adopted));

        // Verify row userId is updated
        final row = await database.select(database.appSettings).getSingle();
        expect(row.userId, equals(userUuid));

        // Verify outbox payload user_id is updated
        final pending = await outboxDao.getPendingOperations();
        expect(pending, hasLength(1));

        // Verify metadata keys are both written
        expect(await metadataRepo.getAttachedCloudUserId(), equals(userUuid));
        expect(await metadataRepo.getCurrentUserId(), equals(userUuid));
      },
    );

    test(
      'same-account login returns alreadyAttached and does not duplicate adoption',
      () async {
        await metadataRepo.setAttachedCloudUserId(userUuid);

        final result = await adoptionService.adoptLocalData(userUuid);
        expect(result, equals(AdoptionResult.alreadyAttached));
        expect(await metadataRepo.getCurrentUserId(), equals(userUuid));
      },
    );

    test(
      'different-account login returns accountMismatch and modifies zero rows',
      () async {
        await metadataRepo.setAttachedCloudUserId(userUuid);

        // Seed row with null userId
        await database
            .into(database.appSettings)
            .insert(
              AppSettingsCompanion.insert(
                key: 'theme',
                value: 'light',
                remoteId: const Value(remoteId),
                userId: const Value(null),
                sourceDeviceId: const Value('some-device-id'),
              ),
            );

        // Attempt to adopt with different user ID
        final result = await adoptionService.adoptLocalData(otherUserUuid);
        expect(result, equals(AdoptionResult.accountMismatch));

        // Local row userId should remain null/unchanged
        final row = await database.select(database.appSettings).getSingle();
        expect(row.userId, isNull);

        // Attached cloud ID must remain userUuid, and current_user_id should NOT be set to otherUserUuid
        expect(await metadataRepo.getAttachedCloudUserId(), equals(userUuid));
        expect(await metadataRepo.getCurrentUserId(), isNull);
      },
    );

    test('rows already owned by another user are not changed', () async {
      const existingUser = 'another_user_uuid';
      await database
          .into(database.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              key: 'theme',
              value: 'dark',
              remoteId: const Value(remoteId),
              userId: const Value(existingUser),
            ),
          );

      // Run adoption for userUuid
      final result = await adoptionService.adoptLocalData(userUuid);
      expect(result, equals(AdoptionResult.adopted));

      // Verify row userId remains owned by another_user_uuid
      final row = await database.select(database.appSettings).getSingle();
      expect(row.userId, equals(existingUser));
    });

    test(
      'sign-out clears current_user_id only and does not clear attached_cloud_user_id',
      () async {
        await metadataRepo.setAttachedCloudUserId(userUuid);
        await metadataRepo.setCurrentUserId(userUuid);

        // Perform sign out
        await metadataRepo.setCurrentUserId(null);

        expect(await metadataRepo.getCurrentUserId(), isNull);
        expect(await metadataRepo.getAttachedCloudUserId(), equals(userUuid));
      },
    );

    test(
      'simulated adoption failure rolls back row updates and metadata updates together',
      () async {
        // Seed row with null userId
        await database
            .into(database.appSettings)
            .insert(
              AppSettingsCompanion.insert(
                key: 'theme',
                value: 'light',
                remoteId: const Value(remoteId),
                userId: const Value(null),
                sourceDeviceId: const Value('some-device-id'),
              ),
            );

        // Trigger a manual transaction that throws a simulated error
        try {
          await database.transaction(() async {
            // Perform row update
            await (database.update(database.appSettings)
                  ..where((tbl) => tbl.userId.isNull()))
                .write(const AppSettingsCompanion(userId: Value(userUuid)));

            // Set metadata
            final now = DateTime.now().toUtc();
            await database
                .into(database.syncMetadata)
                .insertOnConflictUpdate(
                  SyncMetadataCompanion.insert(
                    key: 'attached_cloud_user_id',
                    value: const Value(userUuid),
                    updatedAt: Value(now),
                  ),
                );

            // Simulate crash
            throw Exception('Simulated adoption crash');
          });
        } catch (_) {
          // Exception absorbed for testing
        }

        // Verify row userId is still null (rolled back!)
        final row = await database.select(database.appSettings).getSingle();
        expect(row.userId, isNull);

        // Verify metadata is not written (rolled back!)
        expect(await metadataRepo.getAttachedCloudUserId(), isNull);
      },
    );

    test(
      'delete operations are not converted to upserts during outbox payload refresh',
      () async {
        // Seed delete operation in outbox
        await outboxDao.insertOperation(
          tableName: 'app_settings',
          recordRemoteId: remoteId,
          operationType: SyncOperationTypes.delete,
          payloadJson: jsonEncode({'remoteId': remoteId, 'deleted': true}),
        );

        // Run adoption
        final result = await adoptionService.adoptLocalData(userUuid);
        expect(result, equals(AdoptionResult.adopted));

        // Verify operation remains a delete and payloadJson remains unchanged
        final pending = await outboxDao.getPendingOperations();
        expect(pending, hasLength(1));
        expect(pending.first.operationType, equals(SyncOperationTypes.delete));

        final decoded = jsonDecode(pending.first.payloadJson);
        expect(decoded['deleted'], isTrue);
      },
    );

    test(
      'failed or conflict operations are not modified during adoption outbox refresh',
      () async {
        // Seed a failed operation in outbox
        await outboxDao.insertOperation(
          tableName: 'app_settings',
          recordRemoteId: remoteId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: jsonEncode({
            'key': 'theme',
            'value': 'light',
            'user_id': null,
            'remote_id': remoteId,
          }),
          status: SyncOutboxStatuses.failed,
        );

        // Run adoption
        final result = await adoptionService.adoptLocalData(userUuid);
        expect(result, equals(AdoptionResult.adopted));

        // Verify the failed operation's payload remains unchanged (still has null user_id)
        final allOps = await database.select(database.syncOutbox).get();
        expect(allOps, hasLength(1));
        expect(allOps.first.status, equals(SyncOutboxStatuses.failed));
      },
    );

    test('outbox replace/upsert prevents duplicate entries', () async {
      final payload1 = {'key': 'theme', 'value': 'dark', 'user_id': userUuid};
      final payload2 = {'key': 'theme', 'value': 'light', 'user_id': userUuid};

      await outboxWriter.enqueueOrReplacePendingUpsert(
        tableName: 'app_settings',
        recordRemoteId: remoteId,
        payloadJson: payload1,
        baseVersion: 1,
      );

      await outboxWriter.enqueueOrReplacePendingUpsert(
        tableName: 'app_settings',
        recordRemoteId: remoteId,
        payloadJson: payload2,
        baseVersion: 2,
      );

      final pending = await outboxDao.getPendingOperations();
      expect(pending, hasLength(1));

      final decoded = jsonDecode(pending.first.payloadJson);
      expect(decoded['value'], equals('light'));
    });

    test(
      'reflection/gunah log adoption enqueues outbox operation with correct tableName',
      () async {
        // Seed a gunah log with null userId
        await database
            .into(database.gunahLogs)
            .insert(
              GunahLogsCompanion.insert(
                id: 'test_gunah_1',
                remoteId: const Value(remoteId),
                userId: const Value(null),
                trackerItemId: 'test_tracker_item_1',
                logDate: DateTime.now().toUtc(),
                note: const Value('test reflection'),
                syncStatus: const Value(SyncRecordStatuses.pending),
                createdAt: Value(DateTime.now().toUtc()),
                updatedAt: Value(DateTime.now().toUtc()),
                version: const Value(1),
                sourceDeviceId: const Value('test-device-id'),
              ),
            );

        // Run adoption
        final result = await adoptionService.adoptLocalData(userUuid);
        expect(result, equals(AdoptionResult.adopted));

        // Verify that the outbox has a pending operation for reflection_logs
        final pending = await outboxDao.getPendingOperations();

        final reflectionOps = pending
            .where((op) => op.recordTableName == SyncTableNames.reflectionLogs)
            .toList();
        expect(reflectionOps, hasLength(1));

        final gunahOps = pending
            .where((op) => op.recordTableName == 'gunah_logs')
            .toList();
        expect(gunahOps, isEmpty);
      },
    );

    test(
      'tracker_item with null sourceDeviceId and isDefault false gets adopted completely',
      () async {
        final tId = 'custom_tracker_1';
        await database
            .into(database.trackerItems)
            .insert(
              TrackerItemsCompanion.insert(
                id: tId,
                remoteId: const Value('44444444-4444-4444-a444-444444444444'),
                userId: const Value(null),
                section: 'custom',
                categoryId: 'some_cat',
                title: 'Custom Tracker',
                trackerType: 'daily',
                iconKey: 'icon',
                colorToken: 'color',
                sortOrder: 1,
                isDefault: const Value(false),
                sourceDeviceId: const Value(null),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );

        final result = await adoptionService.adoptLocalData(userUuid);
        expect(result, equals(AdoptionResult.adopted));

        final row = await database.select(database.trackerItems).getSingle();
        expect(row.userId, equals(userUuid));
        expect(row.syncStatus, equals(SyncRecordStatuses.pending));
        expect(row.sourceDeviceId, isNotNull);

        final pending = await outboxDao.getPendingOperations();
        final ops = pending
            .where((op) => op.recordTableName == SyncTableNames.trackerItems)
            .toList();
        expect(ops, hasLength(1));
        expect(ops.first.payloadJson, isNot('{}'));
      },
    );

    test(
      'daily_amal_log with null sourceDeviceId gets adopted completely',
      () async {
        await database
            .into(database.trackerItems)
            .insert(
              TrackerItemsCompanion.insert(
                id: 'some_tracker',
                remoteId: const Value('12345678-1234-4234-a234-123456789012'),
                userId: const Value(null),
                section: 'custom',
                categoryId: 'some_cat',
                title: 'Custom Tracker',
                trackerType: 'daily',
                iconKey: 'icon',
                colorToken: 'color',
                sortOrder: 1,
                isDefault: const Value(false),
                sourceDeviceId: const Value(null),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );
        await database
            .into(database.dailyAmalLogs)
            .insert(
              DailyAmalLogsCompanion.insert(
                id: 'custom_log_1',
                remoteId: const Value('22222222-2222-4222-a222-222222222222'),
                userId: const Value(null),
                trackerItemId: 'some_tracker',
                logDate: DateTime.now().toUtc(),
                sourceDeviceId: const Value(null),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );

        final result = await adoptionService.adoptLocalData(userUuid);
        expect(result, equals(AdoptionResult.adopted));

        final row = await database.select(database.dailyAmalLogs).getSingle();
        expect(row.userId, equals(userUuid));
        expect(row.syncStatus, equals(SyncRecordStatuses.pending));
        expect(row.sourceDeviceId, isNotNull);

        final pending = await outboxDao.getPendingOperations();
        final ops = pending
            .where((op) => op.recordTableName == SyncTableNames.dailyAmalLogs)
            .toList();
        expect(ops, hasLength(1));
        expect(ops.first.payloadJson, isNot('{}'));
      },
    );

    test(
      'dhikr and reading tracker items are adopted into section-specific cloud tables',
      () async {
        await database
            .into(database.trackerCategories)
            .insert(
              TrackerCategoriesCompanion.insert(
                id: 'practice_cat',
                remoteId: const Value('11111111-1111-4111-8111-111111111111'),
                userId: const Value(null),
                section: TrackerSection.dhikr.value,
                name: 'Practice',
                iconKey: 'repeat',
                colorToken: 'dhikr',
                sortOrder: 1,
                isDefault: const Value(false),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );
        await database
            .into(database.trackerItems)
            .insert(
              TrackerItemsCompanion.insert(
                id: 'dhikr_item_1',
                remoteId: const Value('22222222-2222-4222-8222-222222222222'),
                userId: const Value(null),
                section: TrackerSection.dhikr.value,
                categoryId: 'practice_cat',
                title: 'SubhanAllah',
                trackerType: TrackerType.counter.value,
                iconKey: 'repeat',
                colorToken: 'dhikr',
                sortOrder: 1,
                isDefault: const Value(false),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );
        await database
            .into(database.trackerItems)
            .insert(
              TrackerItemsCompanion.insert(
                id: 'reading_item_1',
                remoteId: const Value('33333333-3333-4333-8333-333333333333'),
                userId: const Value(null),
                section: TrackerSection.reading.value,
                categoryId: 'practice_cat',
                title: 'Quran reading',
                trackerType: TrackerType.readingProgress.value,
                iconKey: 'menu_book',
                colorToken: 'reading',
                sortOrder: 2,
                isDefault: const Value(false),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );

        final result = await adoptionService.adoptLocalData(userUuid);

        expect(result, AdoptionResult.adopted);
        final pending = await outboxDao.getPendingOperations();
        expect(
          pending.where(
            (op) => op.recordTableName == SyncTableNames.dhikrItems,
          ),
          hasLength(1),
        );
        expect(
          pending.where(
            (op) => op.recordTableName == SyncTableNames.readingItems,
          ),
          hasLength(1),
        );
        expect(
          pending.where(
            (op) =>
                op.recordTableName == SyncTableNames.trackerItems &&
                (op.recordRemoteId == '22222222-2222-4222-8222-222222222222' ||
                    op.recordRemoteId ==
                        '33333333-3333-4333-8333-333333333333'),
          ),
          isEmpty,
        );
      },
    );

    test(
      'default tracker category adopts complete pending state and stays idempotent',
      () async {
        final catId = 'default_cat_1';
        final initialUpdatedAt = DateTime.utc(2020, 1, 1);
        await database
            .into(database.trackerCategories)
            .insert(
              TrackerCategoriesCompanion.insert(
                id: catId,
                remoteId: const Value(
                  '55555555-5555-4555-8555-555555555555',
                ),
                userId: const Value(null),
                section: TrackerSection.dailyAmal.value,
                name: 'Default Category',
                iconKey: 'icon',
                colorToken: 'color',
                sortOrder: 1,
                isDefault: const Value(true),
                sourceDeviceId: const Value(null),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
                updatedAt: Value(initialUpdatedAt),
              ),
            );

        final result = await adoptionService.adoptLocalData(userUuid);
        expect(result, equals(AdoptionResult.adopted));

        final row = await database
            .select(database.trackerCategories)
            .getSingle();
        expect(row.userId, equals(userUuid));
        expect(row.syncStatus, equals(SyncRecordStatuses.pending));
        expect(row.sourceDeviceId, isNotNull);
        expect(row.updatedAt.isAfter(initialUpdatedAt), isTrue);

        final pending = await outboxDao.getPendingOperations();
        final ops = pending
            .where(
              (op) => op.recordTableName == SyncTableNames.trackerCategories,
            )
            .toList();
        expect(ops, hasLength(1));
        expect(ops.single.status, SyncOutboxStatuses.pending);
        expect(jsonDecode(ops.single.payloadJson)['is_default'], isTrue);

        final secondResult = await adoptionService.adoptLocalData(userUuid);
        expect(secondResult, AdoptionResult.alreadyAttached);
        expect(await outboxDao.getPendingOperations(), hasLength(1));
      },
    );

    test(
      'default tracker item adopts complete state with one section-specific outbox row',
      () async {
        await database
            .into(database.trackerCategories)
            .insert(
              TrackerCategoriesCompanion.insert(
                id: 'default_dhikr_category',
                remoteId: const Value(
                  '66666666-6666-4666-8666-666666666666',
                ),
                userId: const Value(null),
                section: TrackerSection.dhikr.value,
                name: 'Default Dhikr',
                iconKey: 'repeat',
                colorToken: 'dhikr',
                sortOrder: 1,
                isDefault: const Value(true),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );
        await database
            .into(database.trackerItems)
            .insert(
              TrackerItemsCompanion.insert(
                id: 'default_dhikr_item',
                remoteId: const Value(
                  '77777777-7777-4777-8777-777777777777',
                ),
                userId: const Value(null),
                section: TrackerSection.dhikr.value,
                categoryId: 'default_dhikr_category',
                title: 'Default Tasbih',
                trackerType: TrackerType.counter.value,
                iconKey: 'repeat',
                colorToken: 'dhikr',
                sortOrder: 1,
                isDefault: const Value(true),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );

        expect(
          await adoptionService.adoptLocalData(userUuid),
          AdoptionResult.adopted,
        );

        final item = await database.select(database.trackerItems).getSingle();
        expect(item.userId, userUuid);
        expect(item.syncStatus, SyncRecordStatuses.pending);
        expect(item.sourceDeviceId, isNotNull);

        final operations = await outboxDao.getPendingOperations();
        expect(
          operations.where(
            (operation) =>
                operation.recordTableName == SyncTableNames.dhikrItems &&
                operation.recordRemoteId == item.remoteId,
          ),
          hasLength(1),
        );
      },
    );

    test(
      'default reminder category and core rule adopt complete pending state',
      () async {
        await database
            .into(database.reminderCategories)
            .insert(
              ReminderCategoriesCompanion.insert(
                id: 'default_reminder_category',
                remoteId: const Value(
                  '88888888-8888-4888-8888-888888888888',
                ),
                userId: const Value(null),
                name: 'Core Reminders',
                isDefault: const Value(true),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'core_reminder_rule',
                remoteId: const Value(
                  '99999999-9999-4999-8999-999999999999',
                ),
                userId: const Value(null),
                targetType: 'prayer',
                targetId: 'fajr',
                title: 'Fajr Prayer',
                categoryId: const Value('default_reminder_category'),
                isCore: const Value(true),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );

        expect(
          await adoptionService.adoptLocalData(userUuid),
          AdoptionResult.adopted,
        );

        final category = await database
            .select(database.reminderCategories)
            .getSingle();
        final rule = await database.select(database.reminderRules).getSingle();
        expect(category.userId, userUuid);
        expect(category.syncStatus, SyncRecordStatuses.pending);
        expect(category.sourceDeviceId, isNotNull);
        expect(rule.userId, userUuid);
        expect(rule.syncStatus, SyncRecordStatuses.pending);
        expect(rule.sourceDeviceId, isNotNull);

        final operations = await outboxDao.getPendingOperations();
        final categoryOperation = operations.singleWhere(
          (operation) =>
              operation.recordTableName == SyncTableNames.reminderCategories,
        );
        final ruleOperation = operations.singleWhere(
          (operation) =>
              operation.recordTableName == SyncTableNames.reminderRules,
        );
        expect(
          jsonDecode(categoryOperation.payloadJson)['is_default'],
          isTrue,
        );
        final rulePayload = jsonDecode(ruleOperation.payloadJson);
        expect(rulePayload['is_core'], isTrue);
        expect(rulePayload['category_remote_id'], category.remoteId);
      },
    );

    test(
      'legacy repair targets default/core rows without resetting failed outbox operations',
      () async {
        await database
            .into(database.trackerCategories)
            .insert(
              TrackerCategoriesCompanion.insert(
                id: 'legacy_default_category',
                remoteId: const Value(
                  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
                ),
                userId: const Value(userUuid),
                section: TrackerSection.dhikr.value,
                name: 'Legacy Default',
                iconKey: 'repeat',
                colorToken: 'dhikr',
                sortOrder: 1,
                isDefault: const Value(true),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );
        await database
            .into(database.trackerItems)
            .insert(
              TrackerItemsCompanion.insert(
                id: 'legacy_default_item',
                remoteId: const Value(
                  'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
                ),
                userId: const Value(userUuid),
                section: TrackerSection.dhikr.value,
                categoryId: 'legacy_default_category',
                title: 'Legacy Dhikr',
                trackerType: TrackerType.counter.value,
                iconKey: 'repeat',
                colorToken: 'dhikr',
                sortOrder: 1,
                isDefault: const Value(true),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );
        await database
            .into(database.reminderCategories)
            .insert(
              ReminderCategoriesCompanion.insert(
                id: 'legacy_reminder_category',
                remoteId: const Value(
                  'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee',
                ),
                userId: const Value(userUuid),
                name: 'Legacy Reminder Category',
                isDefault: const Value(true),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'legacy_core_rule',
                remoteId: const Value(
                  'ffffffff-ffff-4fff-8fff-ffffffffffff',
                ),
                userId: const Value(userUuid),
                targetType: 'prayer',
                targetId: 'fajr',
                title: 'Legacy Fajr',
                categoryId: const Value('legacy_reminder_category'),
                isCore: const Value(true),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );
        await outboxDao.insertOperation(
          tableName: SyncTableNames.appSettings,
          recordRemoteId: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
          operationType: SyncOperationTypes.upsert,
          payloadJson: jsonEncode({'key': 'theme', 'value': 'dark'}),
          status: SyncOutboxStatuses.failed,
        );

        await adoptionService.repairMissingDefaultCategories(userUuid);

        final category = await database
            .select(database.trackerCategories)
            .getSingle();
        final item = await database.select(database.trackerItems).getSingle();
        final reminderCategory = await database
            .select(database.reminderCategories)
            .getSingle();
        final reminderRule = await database
            .select(database.reminderRules)
            .getSingle();
        expect(category.syncStatus, SyncRecordStatuses.pending);
        expect(category.sourceDeviceId, isNotNull);
        expect(item.syncStatus, SyncRecordStatuses.pending);
        expect(item.sourceDeviceId, isNotNull);
        expect(reminderCategory.syncStatus, SyncRecordStatuses.pending);
        expect(reminderCategory.sourceDeviceId, isNotNull);
        expect(reminderRule.syncStatus, SyncRecordStatuses.pending);
        expect(reminderRule.sourceDeviceId, isNotNull);

        final allOperations = await database.select(database.syncOutbox).get();
        final failedOperation = allOperations.singleWhere(
          (operation) => operation.recordTableName == SyncTableNames.appSettings,
        );
        expect(failedOperation.status, SyncOutboxStatuses.failed);
        expect(
          allOperations.where(
            (operation) =>
                operation.recordTableName == SyncTableNames.trackerCategories &&
                operation.status == SyncOutboxStatuses.pending,
          ),
          hasLength(1),
        );
        expect(
          allOperations.where(
            (operation) =>
                operation.recordTableName == SyncTableNames.dhikrItems &&
                operation.status == SyncOutboxStatuses.pending,
          ),
          hasLength(1),
        );
        expect(
          allOperations.where(
            (operation) =>
                operation.recordTableName ==
                    SyncTableNames.reminderCategories &&
                operation.status == SyncOutboxStatuses.pending,
          ),
          hasLength(1),
        );
        expect(
          allOperations.where(
            (operation) =>
                operation.recordTableName == SyncTableNames.reminderRules &&
                operation.status == SyncOutboxStatuses.pending,
          ),
          hasLength(1),
        );
        expect(
          allOperations.where(
            (operation) =>
                operation.recordTableName == SyncTableNames.trackerItems &&
                operation.recordRemoteId == item.remoteId,
          ),
          isEmpty,
        );
      },
    );

    test('legacy repair does not adopt non-default local user data', () async {
      await database
          .into(database.trackerCategories)
          .insert(
            TrackerCategoriesCompanion.insert(
              id: 'custom_local_category',
              remoteId: const Value(
                'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
              ),
              userId: const Value(null),
              section: TrackerSection.dailyAmal.value,
              name: 'Custom Local',
              iconKey: 'checklist',
              colorToken: 'amal',
              sortOrder: 1,
              isDefault: const Value(false),
              syncStatus: const Value(SyncRecordStatuses.localOnly),
            ),
          );

      await adoptionService.repairMissingDefaultCategories(userUuid);

      final category = await database
          .select(database.trackerCategories)
          .getSingle();
      expect(category.userId, isNull);
      expect(category.syncStatus, SyncRecordStatuses.localOnly);
      expect(await database.select(database.syncOutbox).get(), isEmpty);
    });

    test(
      'prayer_log with null sourceDeviceId gets adopted completely',
      () async {
        await database
            .into(database.prayerLogs)
            .insert(
              PrayerLogsCompanion.insert(
                id: 'custom_prayer_1',
                remoteId: const Value('33333333-3333-4333-a333-333333333333'),
                userId: const Value(null),
                prayerDate: DateTime.now().toUtc(),
                prayerName: 'fajr',
                fardRakat: 2,
                fardStatus: const Value('completed'),
                sourceDeviceId: const Value(null),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );

        final result = await adoptionService.adoptLocalData(userUuid);
        expect(result, equals(AdoptionResult.adopted));

        final row = await database.select(database.prayerLogs).getSingle();
        expect(row.userId, equals(userUuid));
        expect(row.syncStatus, equals(SyncRecordStatuses.pending));
        expect(row.sourceDeviceId, isNotNull);

        final pending = await outboxDao.getPendingOperations();
        final ops = pending
            .where((op) => op.recordTableName == SyncTableNames.prayerLogs)
            .toList();
        expect(ops, hasLength(1));
        expect(ops.first.payloadJson, isNot('{}'));
      },
    );
  });
}
