import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/restore/domain/bootstrap_restore_client.dart';
import 'package:islamic_amal_tracker_v2/core/restore/domain/bootstrap_restore_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/item_metadata_repair.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/item_metadata_sync.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

const _userId = '11111111-1111-4111-a111-111111111111';

/// The one-time repair of item metadata lost before 2026-11-17 (CLAUDE.md
/// section 82).
void main() {
  late AppDatabase database;
  late TrackerRepository repository;
  late DuaEntry dua;
  final isha = RoutineTimeKey.builtin(RoutineSlot.afterIsha);
  final sleep = RoutineTimeKey.builtin(RoutineSlot.beforeSleep);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(database: database);
    await database.seedInitialData();
    final duas = await database.select(database.duaEntries).get();
    final matcher = ItemMetadataRepair.buildDuaTitleMatcher(duas);
    dua = duas.firstWhere((entry) => matcher(entry.title)?.id == entry.id);
  });

  tearDown(() => database.close());

  Future<TrackerItem> itemById(String id) => (database.select(
    database.trackerItems,
  )..where((item) => item.id.equals(id))).getSingle();

  Future<void> setMetadata(String id, String? metadataJson) =>
      (database.update(database.trackerItems)
            ..where((item) => item.id.equals(id)))
          .write(TrackerItemsCompanion(metadataJson: Value(metadataJson)));

  Future<String> addDua(RoutineTimeKey key) async =>
      (await repository.addDuaToRoutine(dua, key)).trackerItemId;

  /// A second item of [dua], as addDuaToRoutine made it while the link of
  /// the first was lost.
  Future<String> copyOf(String id, RoutineTimeKey key) async {
    final first = await itemById(id);
    final copyId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: first.categoryId,
      title: first.title,
      trackerType: TrackerType.boolean,
      iconKey: 'menu_book',
      colorToken: 'amal',
      metadataJson: jsonEncode({
        'source': 'dua',
        'duaId': dua.id,
        'sourceReference': dua.sourceReference,
      }),
    );
    await repository.setItemTimeKeys(trackerItemId: copyId, keys: [key]);
    await (database.update(database.trackerItems)
          ..where((item) => item.id.equals(copyId)))
        .write(
          TrackerItemsCompanion(
            createdAt: Value(first.createdAt.add(const Duration(days: 1))),
          ),
        );
    return copyId;
  }

  group('repository', () {
    test('a dua item that lost its link is linked again by title', () async {
      final id = await addDua(isha);
      await setMetadata(id, null);

      final duas = await database.select(database.duaEntries).get();
      final linked = await repository.relinkDuaItemsByTitle(
        ItemMetadataRepair.buildDuaTitleMatcher(duas),
      );

      expect(linked, 1);
      final metadata = ItemMetadataSync.decode((await itemById(id)).metadataJson);
      expect(metadata['source'], 'dua');
      expect(metadata['duaId'], dua.id);
      expect(metadata['sourceReference'], dua.sourceReference);
    });

    test('addDuaToRoutine links a lost item again instead of copying it',
        () async {
      final id = await addDua(isha);
      await setMetadata(id, null);

      final result = await repository.addDuaToRoutine(dua, sleep);

      expect(result.wasCreated, isFalse);
      expect(result.trackerItemId, id);
      final items = await repository.getItems(TrackerSection.dailyAmal);
      expect(items.where((item) => item.title == dua.title), hasLength(1));
      final metadata = ItemMetadataSync.decode((await itemById(id)).metadataJson);
      expect(metadata['duaId'], dua.id);
    });

    test('copies of a dua merge into the oldest, with all their times',
        () async {
      final first = await addDua(isha);
      final copy = await copyOf(first, sleep);

      expect(await repository.mergeDuplicateDuaItems(), 1);

      final kept = await itemById(first);
      expect(
        RoutineTimeKey.listFromValue(kept.routineSlot),
        [isha, sleep],
      );
      expect((await itemById(copy)).isArchived, isTrue);
      expect(await repository.mergeDuplicateDuaItems(), 0);
    });

    test('the copy with a reminder is the one kept', () async {
      final first = await addDua(isha);
      final copy = await copyOf(first, sleep);
      await (database.update(database.trackerItems)
            ..where((item) => item.id.equals(copy)))
          .write(const TrackerItemsCompanion(reminderEnabled: Value(true)));

      expect(await repository.mergeDuplicateDuaItems(), 1);
      expect((await itemById(first)).isArchived, isTrue);
      expect((await itemById(copy)).isArchived, isFalse);
    });

    test('copies that each have a reminder are left alone', () async {
      final first = await addDua(isha);
      final copy = await copyOf(first, sleep);
      await database.update(database.trackerItems).write(
        const TrackerItemsCompanion(reminderEnabled: Value(true)),
      );

      expect(await repository.mergeDuplicateDuaItems(), 0);
      expect((await itemById(first)).isArchived, isFalse);
      expect((await itemById(copy)).isArchived, isFalse);
    });

    test('metadata the server row has is added and pushed', () async {
      final id = await addDua(isha);
      final item = await itemById(id);
      final lost = ItemMetadataSync.decode(item.metadataJson);
      await setMetadata(id, '{"slot_targets":{"after_isha":3}}');
      await database.delete(database.syncOutbox).go();

      final written = await repository.repairItemMetadataFromServer(
        {item.remoteId: RemoteItemMetadata(lost, complete: true)},
        serverLacksMetadataJson: {item.remoteId},
      );

      expect(written, 1);
      final metadata = ItemMetadataSync.decode((await itemById(id)).metadataJson);
      expect(metadata, {
        ...lost,
        'slot_targets': {'after_isha': 3},
      });
      final ops = await database.select(database.syncOutbox).get();
      expect(ops, hasLength(1));
      final payload = jsonDecode(ops.single.payloadJson) as Map;
      expect(payload['metadata_json'], metadata);
    });

    test('an item the server already has whole is not written', () async {
      final id = await addDua(isha);
      final item = await itemById(id);
      await database.delete(database.syncOutbox).go();

      final written = await repository.repairItemMetadataFromServer(
        {
          item.remoteId: RemoteItemMetadata(
            ItemMetadataSync.decode(item.metadataJson),
            complete: true,
          ),
        },
        serverLacksMetadataJson: const {},
      );

      expect(written, 0);
      expect(await database.select(database.syncOutbox).get(), isEmpty);
    });
  });

  group('ItemMetadataRepair', () {
    late _FakeRestoreClient client;
    late SyncMetadataDao metadataDao;
    late ItemMetadataRepair repair;

    setUp(() {
      client = _FakeRestoreClient();
      metadataDao = SyncMetadataDao(database);
      repair = ItemMetadataRepair(
        database: database,
        restoreClient: client,
        repository: repository,
        metadataDao: metadataDao,
        deviceIdReader: () async => '22222222-2222-4222-a222-222222222222',
      );
    });

    test('runs once per account and repairs from every page', () async {
      final first = await addDua(isha);
      final copy = await copyOf(first, sleep);
      final firstItem = await itemById(first);
      final lost = ItemMetadataSync.decode(firstItem.metadataJson);
      await setMetadata(first, null);
      client.pages = [
        [
          {'id': firstItem.remoteId, 'metadata_json': <String, dynamic>{}},
        ],
        [
          {
            'id': (await itemById(copy)).remoteId,
            'metadata_json': {'source': 'dua', 'duaId': dua.id},
          },
        ],
      ];
      // The server still has the first item's metadata in schedule_json.
      client.pages.first.first['schedule_json'] = lost;

      final result = await repair.runOnce(userId: _userId);

      expect(result, isNotNull);
      // The copy already has all its row has, and the row has metadata_json.
      expect(result!.repairedFromServer, 1);
      expect(result.archivedCopies, 1);
      expect(client.calls, 2);
      expect((await itemById(copy)).isArchived, isTrue);
      final kept = await itemById(first);
      expect(ItemMetadataSync.decode(kept.metadataJson)['duaId'], dua.id);
      expect(RoutineTimeKey.listFromValue(kept.routineSlot), [isha, sleep]);
      expect(
        await metadataDao.getValue('${ItemMetadataRepair.keyPrefix}$_userId'),
        ItemMetadataRepair.doneValue,
      );

      expect(await repair.runOnce(userId: _userId), isNull);
      expect(client.calls, 2);
    });

    test('a failed run is tried again, at most three times', () async {
      client.fail = true;
      for (var attempt = 0; attempt < ItemMetadataRepair.maxAttempts; attempt++) {
        await expectLater(repair.runOnce(userId: _userId), throwsStateError);
      }
      expect(await repair.runOnce(userId: _userId), isNull);
      expect(client.calls, ItemMetadataRepair.maxAttempts);
    });
  });
}

final class _FakeRestoreClient implements BootstrapRestoreClient {
  List<List<Map<String, dynamic>>> pages = [[]];
  bool fail = false;
  int calls = 0;

  @override
  Future<BootstrapRestoreResponse> bootstrapRestore({
    required String deviceId,
    required int schemaVersion,
    String? snapshotCursor,
    String? sinceCursor,
  }) async {
    final index = calls++;
    if (fail) throw StateError('offline');
    return BootstrapRestoreResponse(
      snapshotCursor: 'snapshot',
      nextSinceCursor: 'page-${index + 1}',
      hasMore: index + 1 < pages.length,
      tables: BootstrapRestoreTables(
        appSettings: const [],
        trackerCategories: const [],
        trackerItems: pages[index],
        dailyAmalLogs: const [],
        dhikrItems: const [],
        dhikrLogs: const [],
        readingItems: const [],
        readingLogs: const [],
        reflectionLogs: const [],
        duaUserStates: const [],
        prayerLogs: const [],
        kazaTrackers: const [],
        kazaLogs: const [],
        reminderCategories: const [],
        reminderRules: const [],
      ),
    );
  }
}
