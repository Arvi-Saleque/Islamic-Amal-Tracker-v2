import 'syncable_table_registry.dart';

abstract interface class SoftDeletePolicy {
  bool isSyncableTable(String tableName);

  bool mustUseSoftDelete(String tableName);

  String deletedAtColumnFor(String tableName);
}

final class DefaultSoftDeletePolicy implements SoftDeletePolicy {
  const DefaultSoftDeletePolicy();

  static const deletedAtWireColumnName = 'deleted_at';

  String localDeletedAtFieldName(String tableName) => 'deletedAt';

  @override
  bool isSyncableTable(String tableName) {
    return _definitionFor(tableName) != null;
  }

  @override
  bool mustUseSoftDelete(String tableName) {
    final definition = _definitionFor(tableName);
    if (definition == null) {
      return false;
    }

    if (!definition.requiredForBackendMvp) {
      return false;
    }

    // app_settings is single-user scoped app state. It still uses soft delete so
    // a future settings reset/delete can sync as a tombstone instead of letting
    // older cloud state reappear during restore.
    return true;
  }

  @override
  String deletedAtColumnFor(String tableName) {
    if (!isSyncableTable(tableName)) {
      throw ArgumentError.value(
        tableName,
        'tableName',
        'Unknown syncable table.',
      );
    }

    return deletedAtWireColumnName;
  }

  SyncableTableDefinition? _definitionFor(String tableName) {
    try {
      return SyncableTableRegistry.byWireName(tableName);
    } on ArgumentError {
      return null;
    }
  }
}
