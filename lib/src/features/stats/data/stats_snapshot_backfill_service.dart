import '../../../core/database/app_database.dart';

class StatsSnapshotBackfillService {
  const StatsSnapshotBackfillService(this._database);

  final AppDatabase _database;

  Future<void> backfillMissingSnapshots() async {
    await _database.transaction(() async {
      await _backfillDailyAmalSnapshots();
      await _backfillDhikrSnapshots();
      await _backfillReadingSnapshots();
      await _backfillReflectionSnapshots();
    });
  }

  Future<void> _backfillDailyAmalSnapshots() {
    return _backfillTrackerSnapshots(
      tableName: 'daily_amal_logs',
      includeTargetValue: true,
      includeUnit: true,
    );
  }

  Future<void> _backfillDhikrSnapshots() {
    return _backfillTrackerSnapshots(
      tableName: 'dhikr_logs',
      includeUnit: true,
      fallbackUnitExpression: "'times'",
    );
  }

  Future<void> _backfillReadingSnapshots() {
    return _backfillTrackerSnapshots(
      tableName: 'reading_logs',
      includeTargetValue: true,
      includeUnit: true,
    );
  }

  Future<void> _backfillReflectionSnapshots() {
    return _backfillTrackerSnapshots(tableName: 'gunah_logs');
  }

  Future<void> _backfillTrackerSnapshots({
    required String tableName,
    bool includeTargetValue = false,
    bool includeUnit = false,
    String? fallbackUnitExpression,
  }) {
    final assignments = [
      _coalesceFromItem(
        tableName: tableName,
        columnName: 'item_title_snapshot',
        itemExpression: 'items.title',
      ),
      _coalesceFromItem(
        tableName: tableName,
        columnName: 'category_name_snapshot',
        itemExpression: 'categories.name',
      ),
      _coalesceFromItem(
        tableName: tableName,
        columnName: 'icon_key_snapshot',
        itemExpression: 'items.icon_key',
      ),
      _coalesceFromItem(
        tableName: tableName,
        columnName: 'color_token_snapshot',
        itemExpression: 'items.color_token',
      ),
      _coalesceFromItem(
        tableName: tableName,
        columnName: 'tracker_type_snapshot',
        itemExpression: 'items.tracker_type',
      ),
    ];

    final whereClauses = [
      'item_title_snapshot IS NULL',
      'icon_key_snapshot IS NULL',
      'color_token_snapshot IS NULL',
      'tracker_type_snapshot IS NULL',
      '(category_name_snapshot IS NULL AND (SELECT name FROM tracker_categories WHERE id = (SELECT category_id FROM tracker_items WHERE id = $tableName.tracker_item_id)) IS NOT NULL)',
    ];

    if (includeTargetValue) {
      assignments.add(
        _coalesceFromItem(
          tableName: tableName,
          columnName: 'target_value_snapshot',
          itemExpression: 'items.target_value',
        ),
      );
      whereClauses.add(
        '(target_value_snapshot IS NULL AND (SELECT target_value FROM tracker_items WHERE id = $tableName.tracker_item_id) IS NOT NULL)',
      );
    }

    if (includeUnit) {
      assignments.add(
        _coalesceFromItem(
          tableName: tableName,
          columnName: 'unit_snapshot',
          itemExpression: fallbackUnitExpression == null
              ? 'items.unit'
              : 'COALESCE(items.unit, $fallbackUnitExpression)',
        ),
      );
      whereClauses.add(
        fallbackUnitExpression == null
            ? '(unit_snapshot IS NULL AND (SELECT unit FROM tracker_items WHERE id = $tableName.tracker_item_id) IS NOT NULL)'
            : 'unit_snapshot IS NULL',
      );
    }

    return _database.customStatement('''
      UPDATE $tableName
      SET ${assignments.join(',')}
      WHERE ${whereClauses.join(' OR ')}
    ''');
  }
}

String _coalesceFromItem({
  required String tableName,
  required String columnName,
  required String itemExpression,
}) {
  return '''
    $columnName = COALESCE(
      $columnName,
      (
        SELECT $itemExpression
        FROM tracker_items AS items
        LEFT JOIN tracker_categories AS categories
          ON categories.id = items.category_id
        WHERE items.id = $tableName.tracker_item_id
      )
    )''';
}
