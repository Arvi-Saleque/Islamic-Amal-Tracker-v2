import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/day_plan.dart';
import '../domain/plan_block_time.dart';

final dayPlannerRepositoryProvider = Provider<DayPlannerRepository>((ref) {
  return DayPlannerRepository(ref.watch(appDatabaseProvider));
});

/// Day planner storage (schema 29). Rows are `local_only` until the planner
/// tables are synced (phase 1b).
class DayPlannerRepository {
  DayPlannerRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;
  static const _uuid = Uuid();

  DateTime get _nowUtc => _clock().toUtc();

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static PlanBlockRule ruleFromRow(PlanBlock row) => PlanBlockRule(
    id: row.id,
    title: row.title,
    note: row.note,
    category: row.category,
    start: PlanTimePoint(
      anchor: PlanAnchor.fromValue(row.startAnchor),
      minutes: row.startMinutes,
    ),
    end: PlanTimePoint(
      anchor: PlanAnchor.fromValue(row.endAnchor),
      minutes: row.endMinutes,
    ),
    repeat: PlanRepeat(
      weekdays: PlanRepeat.weekdaysFromMask(row.weekdaysMask),
      onDate: row.onDate,
    ),
    sortOrder: row.sortOrder,
  );

  // Blocks ------------------------------------------------------------------

  Stream<List<PlanBlockRule>> watchRules() {
    final query = _db.select(_db.planBlocks)
      ..where((b) => b.deletedAt.isNull() & b.isArchived.equals(false))
      ..orderBy([
        (b) => OrderingTerm.asc(b.sortOrder),
        (b) => OrderingTerm.asc(b.createdAt),
      ]);
    return query.watch().map((rows) => rows.map(ruleFromRow).toList());
  }

  Future<PlanBlockRule?> ruleById(String id) async {
    final row = await (_db.select(
      _db.planBlocks,
    )..where((b) => b.id.equals(id) & b.deletedAt.isNull())).getSingleOrNull();
    return row == null ? null : ruleFromRow(row);
  }

  /// Inserts a new block ([id] null) or updates one. Returns the block id.
  Future<String> saveBlock({
    String? id,
    required String title,
    String? note,
    required String category,
    required PlanTimePoint start,
    required PlanTimePoint end,
    required PlanRepeat repeat,
  }) async {
    final trimmedNote = note?.trim();
    final fields = PlanBlocksCompanion(
      title: Value(title.trim()),
      note: Value(
        trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
      ),
      category: Value(category),
      startAnchor: Value(start.anchor.value),
      startMinutes: Value(start.minutes),
      endAnchor: Value(end.anchor.value),
      endMinutes: Value(end.minutes),
      weekdaysMask: Value(repeat.mask),
      onDate: Value(repeat.onDate == null ? null : _dateOnly(repeat.onDate!)),
      updatedAt: Value(_nowUtc),
    );

    if (id != null) {
      await (_db.update(
        _db.planBlocks,
      )..where((b) => b.id.equals(id))).write(fields);
      return id;
    }

    final newId = _uuid.v4();
    final maxOrder = _db.planBlocks.sortOrder.max();
    final row = await (_db.selectOnly(
      _db.planBlocks,
    )..addColumns([maxOrder])).getSingle();
    await _db
        .into(_db.planBlocks)
        .insert(
          fields.copyWith(
            id: Value(newId),
            sortOrder: Value((row.read(maxOrder) ?? -1) + 1),
            createdAt: Value(_nowUtc),
          ),
        );
    return newId;
  }

  /// Soft delete; the block's past statuses stay.
  Future<void> deleteBlock(String id) async {
    await (_db.update(_db.planBlocks)..where((b) => b.id.equals(id))).write(
      PlanBlocksCompanion(
        isArchived: const Value(true),
        deletedAt: Value(_nowUtc),
        updatedAt: Value(_nowUtc),
      ),
    );
  }

  // Day statuses ------------------------------------------------------------

  static String statusKey(String blockId, DateTime day) {
    final d = _dateOnly(day);
    return '$blockId@${d.year}-${d.month}-${d.day}';
  }

  /// Statuses of [days], keyed by [statusKey].
  Stream<Map<String, BlockDayState>> watchStatuses(List<DateTime> days) {
    final dates = days.map(_dateOnly).toList();
    const converter = CalendarDayConverter();
    final query = _db.select(_db.blockDayStatuses)
      ..where(
        (s) =>
            s.deletedAt.isNull() &
            s.day.isIn(dates.map(converter.toSql).toList()),
      );
    return query.watch().map(
      (rows) => {
        for (final row in rows)
          statusKey(row.blockId, row.day): ?BlockDayState.fromValue(row.status),
      },
    );
  }

  /// Sets ([state] non-null) or clears the status of [blockId] on [day].
  Future<void> setStatus(
    String blockId,
    DateTime day,
    BlockDayState? state,
  ) async {
    final date = _dateOnly(day);
    await _db.transaction(() async {
      final existing =
          await (_db.select(_db.blockDayStatuses)..where(
                (s) =>
                    s.blockId.equals(blockId) & s.day.isCalendarDayValue(date),
              ))
              .getSingleOrNull();
      if (existing == null) {
        if (state == null) return;
        await _db
            .into(_db.blockDayStatuses)
            .insert(
              BlockDayStatusesCompanion.insert(
                id: _uuid.v4(),
                blockId: blockId,
                day: date,
                status: state.value,
                createdAt: Value(_nowUtc),
                updatedAt: Value(_nowUtc),
              ),
            );
        return;
      }
      await (_db.update(
        _db.blockDayStatuses,
      )..where((s) => s.id.equals(existing.id))).write(
        BlockDayStatusesCompanion(
          status: Value(state?.value ?? existing.status),
          deletedAt: Value(state == null ? _nowUtc : null),
          updatedAt: Value(_nowUtc),
        ),
      );
    });
  }

  // User categories ---------------------------------------------------------

  Stream<List<LifeCategory>> watchCustomCategories({
    bool includeArchived = false,
  }) {
    final query = _db.select(_db.lifeCategories)
      ..where(
        (c) => includeArchived
            ? c.deletedAt.isNull()
            : c.deletedAt.isNull() & c.isArchived.equals(false),
      )
      ..orderBy([
        (c) => OrderingTerm.asc(c.sortOrder),
        (c) => OrderingTerm.asc(c.createdAt),
      ]);
    return query.watch();
  }

  Future<String> addCategory({
    required String name,
    required String iconKey,
    required String colorKey,
  }) async {
    final id = _uuid.v4();
    final maxOrder = _db.lifeCategories.sortOrder.max();
    final row = await (_db.selectOnly(
      _db.lifeCategories,
    )..addColumns([maxOrder])).getSingle();
    await _db
        .into(_db.lifeCategories)
        .insert(
          LifeCategoriesCompanion.insert(
            id: id,
            name: name.trim(),
            iconKey: iconKey,
            colorKey: colorKey,
            sortOrder: Value((row.read(maxOrder) ?? -1) + 1),
            createdAt: Value(_nowUtc),
            updatedAt: Value(_nowUtc),
          ),
        );
    return id;
  }

  Future<void> updateCategory(
    String id, {
    required String name,
    required String iconKey,
    required String colorKey,
  }) async {
    await (_db.update(_db.lifeCategories)..where((c) => c.id.equals(id))).write(
      LifeCategoriesCompanion(
        name: Value(name.trim()),
        iconKey: Value(iconKey),
        colorKey: Value(colorKey),
        updatedAt: Value(_nowUtc),
      ),
    );
  }

  /// Hides the category from pickers; blocks that use it keep its name.
  Future<void> archiveCategory(String id) async {
    await (_db.update(_db.lifeCategories)..where((c) => c.id.equals(id))).write(
      LifeCategoriesCompanion(
        isArchived: const Value(true),
        updatedAt: Value(_nowUtc),
      ),
    );
  }
}
