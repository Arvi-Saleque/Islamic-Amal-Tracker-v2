import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';

/// Pulled reading logs must each keep a real id. Before 2.3.6 a new or
/// updated row got id '', so the second one failed on reading_logs.id and
/// every pull stopped (customer report, 2026-11-29).
void main() {
  late AppDatabase database;
  late Phase7SyncRemoteApplier applier;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    applier = Phase7SyncRemoteApplier(database);
  });

  tearDown(() => database.close());

  Future<void> pull(List<SyncPullChange> changes) {
    return database.transaction(
      () => applier.applyChanges(
        changes,
        lastSyncedAt: DateTime.utc(2026, 11, 29),
      ),
    );
  }

  Future<List<ReadingLog>> logs() => (database.select(
    database.readingLogs,
  )..orderBy([(row) => OrderingTerm(expression: row.remoteId)])).get();

  test('two pulled reading logs both go in, each with its server id', () async {
    await pull([
      _category(),
      _item(),
      _log(_logA, DateTime.utc(2026, 11, 27)),
      _log(_logB, DateTime.utc(2026, 11, 28)),
    ]);

    final rows = await logs();
    expect(rows.map((row) => row.id), [_logA, _logB]);
    expect(rows.map((row) => row.remoteId), [_logA, _logB]);
  });

  test('an update from the server keeps the local id', () async {
    await pull([_category(), _item(), _log(_logA, DateTime.utc(2026, 11, 27))]);
    await pull([
      _log(_logA, DateTime.utc(2026, 11, 27), completed: 9, serverVersion: 30),
      _log(_logB, DateTime.utc(2026, 11, 28), serverVersion: 31),
    ]);

    final rows = await logs();
    expect(rows.map((row) => row.id), [_logA, _logB]);
    expect(rows.first.completedValue, 9);
  });

  test('a log left with an empty id by an older build is repaired', () async {
    await pull([_category(), _item()]);
    final item = await (database.select(
      database.trackerItems,
    )..where((row) => row.remoteId.equals(_itemRemoteId))).getSingle();
    await database
        .into(database.readingLogs)
        .insert(
          ReadingLogsCompanion.insert(
            id: '',
            remoteId: const Value(_logA),
            trackerItemId: item.id,
            logDate: DateTime.utc(2026, 11, 27),
            syncStatus: const Value(SyncRecordStatuses.synced),
          ),
        );

    await pull([_log(_logB, DateTime.utc(2026, 11, 28))]);

    final rows = await logs();
    expect(rows.map((row) => row.id), [_logA, _logB]);
  });
}

const _userId = '123e4567-e89b-42d3-a456-426614174099';
const _categoryRemoteId = '40000000-0000-4000-8000-000000000001';
const _itemRemoteId = '40000000-0000-4000-8000-000000000002';
const _logA = '40000000-0000-4000-8000-00000000000a';
const _logB = '40000000-0000-4000-8000-00000000000b';

Map<String, dynamic> _base(String remoteId) => {
  'remote_id': remoteId,
  'user_id': _userId,
  'created_at': '2026-11-27T10:00:00.000Z',
  'updated_at': '2026-11-27T11:00:00.000Z',
  'deleted_at': null,
  'version': 1,
  'source_device_id': 'device',
};

SyncPullChange _change(
  String table,
  String remoteId,
  int serverVersion,
  Map<String, dynamic> payload,
) {
  return SyncPullChange(
    tableName: table,
    remoteId: remoteId,
    operation: SyncOperationType.upsert,
    serverVersion: serverVersion,
    version: 1,
    deletedAt: null,
    payload: payload,
  );
}

SyncPullChange _category() =>
    _change(SyncTableNames.trackerCategories, _categoryRemoteId, 10, {
      ..._base(_categoryRemoteId),
      'section': TrackerSection.reading.value,
      'name': 'Reading',
      'description': null,
      'icon_key': 'book',
      'color_token': 'reading',
      'sort_order': 1,
      'is_default': false,
      'is_archived': false,
    });

SyncPullChange _item() =>
    _change(SyncTableNames.readingItems, _itemRemoteId, 11, {
      ..._base(_itemRemoteId),
      'section': TrackerSection.reading.value,
      'category_id': _categoryRemoteId,
      'category_remote_id': _categoryRemoteId,
      'title': 'Quran',
      'description': null,
      'tracker_type': TrackerType.readingProgress.value,
      'target_value': 2,
      'unit': 'pages',
      'icon_key': 'book',
      'color_token': 'reading',
      'sort_order': 1,
      'is_default': false,
      'is_favorite': false,
      'is_archived': false,
      'reminder_enabled': false,
      'routine_slot': null,
      'metadata_json': null,
    });

SyncPullChange _log(
  String remoteId,
  DateTime day, {
  double completed = 2,
  int serverVersion = 20,
}) => _change(SyncTableNames.readingLogs, remoteId, serverVersion, {
  ..._base(remoteId),
  'tracker_item_id': _itemRemoteId,
  'tracker_item_remote_id': _itemRemoteId,
  'log_date': day.toIso8601String().substring(0, 10),
  'target_value': 2,
  'completed_value': completed,
  'unit': 'pages',
  'reading_type': 'quran',
});
