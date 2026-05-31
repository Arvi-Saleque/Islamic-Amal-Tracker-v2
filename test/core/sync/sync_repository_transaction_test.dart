import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_repository_transaction.dart';

const _recordRemoteId = '11111111-1111-4111-8111-111111111111';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late SyncRepositoryTransaction transaction;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    transaction = SyncRepositoryTransaction(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('commits the local mutation and outbox operation together', () async {
    final writer = SyncOutboxWriter(outboxDao);

    await transaction.runSyncWrite(() async {
      await database
          .into(database.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              key: 'theme_mode',
              value: 'dark',
              remoteId: const Value(_recordRemoteId),
            ),
          );
      await writer.enqueueUpsert(
        tableName: SyncTableNames.appSettings,
        recordRemoteId: _recordRemoteId,
        payloadJson: const {'key': 'theme_mode', 'value': 'dark'},
        baseVersion: 1,
      );
    });

    expect(await database.select(database.appSettings).get(), hasLength(1));
    expect(await database.select(database.syncOutbox).get(), hasLength(1));
  });

  test('rolls back the local mutation when the outbox writer throws', () async {
    final writer = _ThrowingSyncOutboxWriter(outboxDao);

    await expectLater(
      transaction.runSyncWrite(() async {
        await database
            .into(database.appSettings)
            .insert(
              AppSettingsCompanion.insert(
                key: 'theme_mode',
                value: 'dark',
                remoteId: const Value(_recordRemoteId),
              ),
            );
        await writer.enqueueUpsert(
          tableName: SyncTableNames.appSettings,
          recordRemoteId: _recordRemoteId,
          payloadJson: const {'key': 'theme_mode', 'value': 'dark'},
          baseVersion: 1,
        );
      }),
      throwsStateError,
    );

    expect(await database.select(database.appSettings).get(), isEmpty);
    expect(await database.select(database.syncOutbox).get(), isEmpty);
  });

  test('rolls back the outbox operation when the transaction throws', () async {
    final writer = SyncOutboxWriter(outboxDao);

    await expectLater(
      transaction.runSyncWrite(() async {
        await database
            .into(database.appSettings)
            .insert(
              AppSettingsCompanion.insert(
                key: 'theme_mode',
                value: 'dark',
                remoteId: const Value(_recordRemoteId),
              ),
            );
        await writer.enqueueUpsert(
          tableName: SyncTableNames.appSettings,
          recordRemoteId: _recordRemoteId,
          payloadJson: const {'key': 'theme_mode', 'value': 'dark'},
          baseVersion: 1,
        );
        throw StateError('force rollback after enqueue');
      }),
      throwsStateError,
    );

    expect(await database.select(database.appSettings).get(), isEmpty);
    expect(await database.select(database.syncOutbox).get(), isEmpty);
  });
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
}
