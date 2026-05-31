import 'package:drift/drift.dart';

import '../database/app_database.dart';

class SyncMetadataDao {
  const SyncMetadataDao(this._database);

  final AppDatabase _database;

  Future<String?> getValue(String key) async {
    final row = await (_database.select(
      _database.syncMetadata,
    )..where((metadata) => metadata.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> setValue(String key, String? value) {
    final now = DateTime.now().toUtc();
    return _database
        .into(_database.syncMetadata)
        .insertOnConflictUpdate(
          SyncMetadataCompanion.insert(
            key: key,
            value: Value(value),
            updatedAt: Value(now),
          ),
        );
  }

  Future<void> removeValue(String key) {
    return (_database.delete(
      _database.syncMetadata,
    )..where((metadata) => metadata.key.equals(key))).go();
  }

  Future<Map<String, String?>> getAllMetadata() async {
    final rows = await _database.select(_database.syncMetadata).get();
    return {for (final row in rows) row.key: row.value};
  }
}

