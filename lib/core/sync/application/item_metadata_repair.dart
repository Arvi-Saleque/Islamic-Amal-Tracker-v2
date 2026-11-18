import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_provider.dart';
import '../../../src/core/sync/sync_metadata_dao.dart';
import '../../../src/features/dua/utils/dua_l10n_helper.dart';
import '../../../src/features/settings/data/settings_repository.dart';
import '../../../src/features/tracker/data/tracker_repository.dart';
import '../../restore/application/bootstrap_restore_client_provider.dart';
import '../../restore/domain/bootstrap_restore_client.dart';
import '../domain/item_metadata_sync.dart';
import '../domain/sync_table_names.dart';

final itemMetadataRepairProvider = Provider<ItemMetadataRepair>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return ItemMetadataRepair(
    database: database,
    restoreClient: ref.watch(bootstrapRestoreClientProvider),
    repository: ref.watch(trackerRepositoryProvider),
    metadataDao: SyncMetadataDao(database),
    deviceIdReader: ref.watch(syncDeviceIdServiceProvider).getOrCreateDeviceId,
  );
});

/// What AppSyncService runs after a successful pull (tests override it).
final syncRunItemMetadataRepairProvider =
    Provider<Future<void> Function(String userId)>((ref) {
      return (userId) async {
        await ref.read(itemMetadataRepairProvider).runOnce(userId: userId);
      };
    });

/// What one repair run did.
final class ItemMetadataRepairResult {
  const ItemMetadataRepairResult({
    required this.repairedFromServer,
    required this.relinkedDuas,
    required this.archivedCopies,
  });

  final int repairedFromServer;
  final int relinkedDuas;
  final int archivedCopies;
}

/// One-time repair, per account, of the tracker item metadata older builds
/// lost (CLAUDE.md section 82). Run by AppSyncService after a successful
/// pull:
/// 1. reads every item row of the server (bootstrap restore pages; nothing
///    is written to the server by reading) and gives each local item the
///    metadata keys its row has and the item lacks; items whose row has no
///    `metadata_json` are pushed again, so the server gets it;
/// 2. links dua items that lost their link to their dua by title;
/// 3. merges the copies of a dua that addDuaToRoutine made while the link
///    was lost.
/// A run that fails is tried again on a later sync, at most [maxAttempts]
/// times.
final class ItemMetadataRepair {
  ItemMetadataRepair({
    required AppDatabase database,
    required BootstrapRestoreClient restoreClient,
    required TrackerRepository repository,
    required SyncMetadataDao metadataDao,
    required Future<String> Function() deviceIdReader,
    this.schemaVersion = 5,
  }) : _database = database,
       _restoreClient = restoreClient,
       _repository = repository,
       _metadataDao = metadataDao,
       _deviceIdReader = deviceIdReader;

  static const keyPrefix = 'item_metadata_repair_v1:';
  static const doneValue = 'done';
  static const maxAttempts = 3;
  static const maxPages = 500;

  final AppDatabase _database;
  final BootstrapRestoreClient _restoreClient;
  final TrackerRepository _repository;
  final SyncMetadataDao _metadataDao;
  final Future<String> Function() _deviceIdReader;
  final int schemaVersion;

  /// Runs the repair for [userId] unless it ran (or failed [maxAttempts]
  /// times) already. Null when it did not run.
  Future<ItemMetadataRepairResult?> runOnce({required String userId}) async {
    final key = '$keyPrefix$userId';
    final state = await _metadataDao.getValue(key);
    if (state == doneValue) return null;
    final attempts = int.tryParse(state ?? '') ?? 0;
    if (attempts >= maxAttempts) return null;
    await _metadataDao.setValue(key, '${attempts + 1}');

    final result = await run();
    await _metadataDao.setValue(key, doneValue);
    return result;
  }

  /// The repair itself; see the class comment.
  Future<ItemMetadataRepairResult> run() async {
    final serverMetadata = <String, RemoteItemMetadata?>{};
    final serverLacksMetadataJson = <String>{};
    void collect(String tableName, List<Map<String, dynamic>> rows) {
      for (final row in rows) {
        final id = row['id'] ?? row['remote_id'] ?? row['remoteId'];
        if (id is! String || id.isEmpty || row['deleted_at'] != null) continue;
        serverMetadata[id] = ItemMetadataSync.fromRemote(
          row,
          tableName: tableName,
        );
        if (ItemMetadataSync.decode(row['metadata_json']).isEmpty) {
          serverLacksMetadataJson.add(id);
        }
      }
    }

    final deviceId = await _deviceIdReader();
    String? snapshotCursor;
    String? sinceCursor;
    for (var page = 0; ; page++) {
      if (page >= maxPages) {
        throw StateError('Item metadata repair: too many restore pages.');
      }
      final response = await _restoreClient.bootstrapRestore(
        deviceId: deviceId,
        schemaVersion: schemaVersion,
        snapshotCursor: snapshotCursor,
        sinceCursor: sinceCursor,
      );
      collect(SyncTableNames.trackerItems, response.tables.trackerItems);
      collect(SyncTableNames.dhikrItems, response.tables.dhikrItems);
      collect(SyncTableNames.readingItems, response.tables.readingItems);
      snapshotCursor = response.snapshotCursor;
      sinceCursor = response.nextSinceCursor;
      if (!response.hasMore) break;
    }

    final repaired = await _repository.repairItemMetadataFromServer(
      serverMetadata,
      serverLacksMetadataJson: serverLacksMetadataJson,
    );
    final duaForTitle = buildDuaTitleMatcher(
      await _database.select(_database.duaEntries).get(),
    );
    final relinked = await _repository.relinkDuaItemsByTitle(duaForTitle);
    final archived = await _repository.mergeDuplicateDuaItems();
    return ItemMetadataRepairResult(
      repairedFromServer: repaired,
      relinkedDuas: relinked,
      archivedCopies: archived,
    );
  }

  /// Finds the dua a tracker item title names: its stored title or the
  /// title the app shows in Bangla or English. Null when no dua or more than
  /// one dua has that title.
  static DuaEntry? Function(String title) buildDuaTitleMatcher(
    List<DuaEntry> entries,
  ) {
    final byTitle = <String, Map<String, DuaEntry>>{};
    for (final entry in entries) {
      final titles = {
        entry.title,
        DuaL10nHelper.entryTitleFor(entry, bangla: true),
        DuaL10nHelper.entryTitleFor(entry, bangla: false),
      };
      for (final title in titles) {
        final key = normalizeTitle(title);
        if (key.isEmpty) continue;
        byTitle.putIfAbsent(key, () => <String, DuaEntry>{})[entry.id] = entry;
      }
    }
    return (title) {
      final matches = byTitle[normalizeTitle(title)];
      return matches != null && matches.length == 1
          ? matches.values.single
          : null;
    };
  }

  /// [title] without case, extra spaces or apostrophe variants.
  static String normalizeTitle(String title) => title
      .replaceAll(RegExp('[‘’ʼʹ`´]'), "'")
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();
}
