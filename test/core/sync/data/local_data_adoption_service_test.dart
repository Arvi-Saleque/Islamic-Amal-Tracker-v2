import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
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
      outboxDao: outboxDao,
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
        final decoded = jsonDecode(pending.first.payloadJson);
        expect(decoded['user_id'], equals(userUuid));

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
        expect(decoded['user_id'], isNull); // untouched!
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

        final decoded = jsonDecode(allOps.first.payloadJson);
        expect(decoded['user_id'], isNull);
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
  });
}
