import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/sync/sync_outbox_writer.dart';
import '../../domain/life_category.dart';

/// Wire names of the day planner tables (same as `SyncTableNames`).
abstract final class PlannerSyncTables {
  static const lifeCategories = 'life_categories';
  static const planBlocks = 'plan_blocks';
  static const blockDayStatuses = 'block_day_statuses';

  static const all = {lifeCategories, planBlocks, blockDayStatuses};
}

/// Payloads for the day planner tables (migration 0060 allowlists exactly
/// these keys) and server rows back to local rows.
///
/// References: `plan_blocks.category` is a built-in key or a user
/// category; on the wire a user category is its remote id. `block_id` of a
/// status is the block's remote id on the wire. New rows get id == remoteId,
/// so both are the same in practice; [PlannerSyncRefs] maps them anyway.
abstract final class PlannerSyncMapper {
  static String? _day(DateTime? value) {
    if (value == null) return null;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year.toString().padLeft(4, '0')}-${two(value.month)}-'
        '${two(value.day)}';
  }

  static Map<String, dynamic> _common({
    required String remoteId,
    required DateTime createdAt,
    required DateTime updatedAt,
    required DateTime? deletedAt,
    required int version,
  }) => {
    'remote_id': remoteId,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
    'version': version,
  };

  static Map<String, dynamic> categoryPayload(LifeCategory row) => {
    ..._common(
      remoteId: row.remoteId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
      version: row.version,
    ),
    'name': row.name,
    'icon_key': row.iconKey,
    'color_key': row.colorKey,
    'sort_order': row.sortOrder,
    'is_archived': row.isArchived,
  };

  /// [category] is the wire value (built-in key or the category's remote id).
  static Map<String, dynamic> blockPayload(
    PlanBlock row, {
    required String category,
  }) => {
    ..._common(
      remoteId: row.remoteId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
      version: row.version,
    ),
    'title': row.title,
    'note': row.note,
    'category': category,
    'start_anchor': row.startAnchor,
    'start_minutes': row.startMinutes,
    'end_anchor': row.endAnchor,
    'end_minutes': row.endMinutes,
    'weekdays_mask': row.weekdaysMask,
    'on_date': _day(row.onDate),
    'reminder_offset_minutes': row.reminderOffsetMinutes,
    'sort_order': row.sortOrder,
    'is_archived': row.isArchived,
    'builtin_key': row.builtinKey,
  };

  /// [blockRemoteId] is the block's remote id.
  static Map<String, dynamic> statusPayload(
    BlockDayStatus row, {
    required String blockRemoteId,
  }) => {
    ..._common(
      remoteId: row.remoteId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
      version: row.version,
    ),
    'block_id': blockRemoteId,
    'day': _day(row.day),
    'status': row.status,
    'note': row.note,
  };

  // Reading server rows -----------------------------------------------------

  static String? string(Map<String, dynamic> p, String key) {
    final value = p[key];
    if (value == null) return null;
    final text = value.toString();
    return text.isEmpty ? null : text;
  }

  static int? integer(Map<String, dynamic> p, String key) {
    final value = p[key];
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static bool? boolean(Map<String, dynamic> p, String key) {
    final value = p[key];
    if (value is bool) return value;
    if (value == 'true') return true;
    if (value == 'false') return false;
    return null;
  }

  static DateTime? timestamp(Map<String, dynamic> p, String key) {
    final value = p[key];
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toUtc();
  }

  /// "2026-11-02" (or a timestamp) as a calendar day.
  static DateTime? calendarDay(Map<String, dynamic> p, String key) {
    final text = string(p, key);
    if (text == null) return null;
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
    if (match == null) return null;
    return DateTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  static String remoteIdOf(Map<String, dynamic> p) {
    final id =
        string(p, 'remote_id') ?? string(p, 'remoteId') ?? string(p, 'id');
    if (id == null) {
      throw FormatException('Planner payload requires "remote_id" or "id".', p);
    }
    return id;
  }
}

/// Maps planner references between local ids and remote ids.
class PlannerSyncRefs {
  const PlannerSyncRefs(this._db);

  final AppDatabase _db;

  /// Local category value (built-in key or local category id) to the wire.
  Future<String> remoteCategory(String category) async {
    if (LifeCategoryDefault.fromKey(category) != null) return category;
    final row = await (_db.select(
      _db.lifeCategories,
    )..where((c) => c.id.equals(category))).getSingleOrNull();
    return row?.remoteId ?? category;
  }

  /// Wire category value to the local one.
  Future<String> localCategory(String category) async {
    if (LifeCategoryDefault.fromKey(category) != null) return category;
    final row = await (_db.select(
      _db.lifeCategories,
    )..where((c) => c.remoteId.equals(category))).getSingleOrNull();
    return row?.id ?? category;
  }

  Future<String> remoteBlockId(String blockId) async {
    final row = await (_db.select(
      _db.planBlocks,
    )..where((b) => b.id.equals(blockId))).getSingleOrNull();
    return row?.remoteId ?? blockId;
  }

  Future<String> localBlockId(String blockRemoteId) async {
    final row = await (_db.select(
      _db.planBlocks,
    )..where((b) => b.remoteId.equals(blockRemoteId))).getSingleOrNull();
    return row?.id ?? blockRemoteId;
  }

  Future<Map<String, dynamic>> blockPayload(PlanBlock row) async =>
      PlannerSyncMapper.blockPayload(
        row,
        category: await remoteCategory(row.category),
      );

  Future<Map<String, dynamic>> statusPayload(BlockDayStatus row) async =>
      PlannerSyncMapper.statusPayload(
        row,
        blockRemoteId: await remoteBlockId(row.blockId),
      );
}

/// Writes server rows of the planner tables into the local database.
class PlannerRemoteWriter {
  PlannerRemoteWriter(this._db) : _refs = PlannerSyncRefs(_db);

  final AppDatabase _db;
  final PlannerSyncRefs _refs;

  /// The local row's sync status for [remoteId], or for the local twin with
  /// the same natural key: a status row of the same block and day, a block
  /// changing the same built-in routine time (null when there is none).
  Future<String?> localSyncStatus(
    String tableName,
    String remoteId,
    Map<String, dynamic> payload,
  ) async {
    switch (tableName) {
      case PlannerSyncTables.lifeCategories:
        return (await (_db.select(
              _db.lifeCategories,
            )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull())
            ?.syncStatus;
      case PlannerSyncTables.planBlocks:
        return (await _existingBlock(remoteId, payload))?.syncStatus;
      case PlannerSyncTables.blockDayStatuses:
        return (await _existingStatus(remoteId, payload))?.syncStatus;
      default:
        throw ArgumentError.value(tableName, 'tableName');
    }
  }

  /// The row with [remoteId], else the live local row changing the same
  /// built-in routine time (made on this phone before the other phone's row
  /// arrived). That row takes the server's id, so there is never a second
  /// one; nothing refers to a built-in time's row by id.
  Future<PlanBlock?> _existingBlock(
    String remoteId,
    Map<String, dynamic> payload,
  ) async {
    final byRemote = await (_db.select(
      _db.planBlocks,
    )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull();
    if (byRemote != null) return byRemote;
    final builtinKey = PlannerSyncMapper.string(payload, 'builtin_key');
    if (builtinKey == null ||
        PlannerSyncMapper.timestamp(payload, 'deleted_at') != null) {
      return null;
    }
    return (_db.select(_db.planBlocks)
          ..where((r) => r.builtinKey.equals(builtinKey) & r.deletedAt.isNull())
          ..limit(1))
        .getSingleOrNull();
  }

  Future<BlockDayStatus?> _existingStatus(
    String remoteId,
    Map<String, dynamic> payload,
  ) async {
    final byRemote = await (_db.select(
      _db.blockDayStatuses,
    )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull();
    if (byRemote != null) return byRemote;
    final blockRemote = PlannerSyncMapper.string(payload, 'block_id');
    final day = PlannerSyncMapper.calendarDay(payload, 'day');
    if (blockRemote == null || day == null) return null;
    final blockId = await _refs.localBlockId(blockRemote);
    return (_db.select(_db.blockDayStatuses)..where(
          (r) => r.blockId.equals(blockId) & r.day.isCalendarDayValue(day),
        ))
        .getSingleOrNull();
  }

  /// Inserts or overwrites the local row with the server's values.
  Future<void> write(
    String tableName,
    Map<String, dynamic> payload, {
    required String remoteId,
    required int version,
    required DateTime lastSyncedAt,
  }) async {
    final p = payload;
    final createdAt =
        PlannerSyncMapper.timestamp(p, 'created_at') ?? DateTime.now().toUtc();
    final updatedAt =
        PlannerSyncMapper.timestamp(p, 'updated_at') ?? DateTime.now().toUtc();
    final deletedAt = PlannerSyncMapper.timestamp(p, 'deleted_at');
    final userId = PlannerSyncMapper.string(p, 'user_id');
    final sourceDeviceId = PlannerSyncMapper.string(p, 'source_device_id');
    Value<String?> userValue() =>
        userId == null ? const Value.absent() : Value(userId);

    switch (tableName) {
      case PlannerSyncTables.lifeCategories:
        final existing = await (_db.select(
          _db.lifeCategories,
        )..where((r) => r.remoteId.equals(remoteId))).getSingleOrNull();
        await _db
            .into(_db.lifeCategories)
            .insertOnConflictUpdate(
              LifeCategoriesCompanion(
                id: Value(existing?.id ?? remoteId),
                remoteId: Value(remoteId),
                userId: userValue(),
                name: Value(
                  PlannerSyncMapper.string(p, 'name') ?? existing?.name ?? '',
                ),
                iconKey: Value(
                  PlannerSyncMapper.string(p, 'icon_key') ?? 'star',
                ),
                colorKey: Value(
                  PlannerSyncMapper.string(p, 'color_key') ?? 'accent',
                ),
                sortOrder: Value(
                  PlannerSyncMapper.integer(p, 'sort_order') ?? 0,
                ),
                isArchived: Value(
                  deletedAt != null ||
                      (PlannerSyncMapper.boolean(p, 'is_archived') ?? false),
                ),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(createdAt),
                updatedAt: Value(updatedAt),
                deletedAt: Value(deletedAt),
                version: Value(version),
                lastSyncedAt: Value(lastSyncedAt),
                sourceDeviceId: Value(sourceDeviceId),
              ),
            );
      case PlannerSyncTables.planBlocks:
        final existing = await _existingBlock(remoteId, p);
        final category = PlannerSyncMapper.string(p, 'category');
        await _db
            .into(_db.planBlocks)
            .insertOnConflictUpdate(
              PlanBlocksCompanion(
                id: Value(existing?.id ?? remoteId),
                remoteId: Value(remoteId),
                userId: userValue(),
                title: Value(
                  PlannerSyncMapper.string(p, 'title') ?? existing?.title ?? '',
                ),
                note: Value(PlannerSyncMapper.string(p, 'note')),
                category: Value(
                  category == null
                      ? existing?.category ?? LifeCategoryDefault.study.key
                      : await _refs.localCategory(category),
                ),
                startAnchor: Value(
                  PlannerSyncMapper.string(p, 'start_anchor') ?? 'fixed',
                ),
                startMinutes: Value(
                  PlannerSyncMapper.integer(p, 'start_minutes') ?? 0,
                ),
                endAnchor: Value(
                  PlannerSyncMapper.string(p, 'end_anchor') ?? 'fixed',
                ),
                endMinutes: Value(
                  PlannerSyncMapper.integer(p, 'end_minutes') ?? 0,
                ),
                weekdaysMask: Value(
                  PlannerSyncMapper.integer(p, 'weekdays_mask') ?? 127,
                ),
                onDate: Value(PlannerSyncMapper.calendarDay(p, 'on_date')),
                reminderOffsetMinutes: Value(
                  PlannerSyncMapper.integer(p, 'reminder_offset_minutes'),
                ),
                sortOrder: Value(
                  PlannerSyncMapper.integer(p, 'sort_order') ?? 0,
                ),
                isArchived: Value(
                  deletedAt != null ||
                      (PlannerSyncMapper.boolean(p, 'is_archived') ?? false),
                ),
                // A row from a server before migration 0061 has no key.
                builtinKey: Value(
                  p.containsKey('builtin_key')
                      ? PlannerSyncMapper.string(p, 'builtin_key')
                      : existing?.builtinKey,
                ),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(createdAt),
                updatedAt: Value(updatedAt),
                deletedAt: Value(deletedAt),
                version: Value(version),
                lastSyncedAt: Value(lastSyncedAt),
                sourceDeviceId: Value(sourceDeviceId),
              ),
            );
      case PlannerSyncTables.blockDayStatuses:
        final existing = await _existingStatus(remoteId, p);
        final blockRemote = PlannerSyncMapper.string(p, 'block_id');
        final day = PlannerSyncMapper.calendarDay(p, 'day') ?? existing?.day;
        if (day == null || (blockRemote == null && existing == null)) {
          throw FormatException(
            'block_day_statuses needs block_id and day.',
            p,
          );
        }
        await _db
            .into(_db.blockDayStatuses)
            .insertOnConflictUpdate(
              BlockDayStatusesCompanion(
                id: Value(existing?.id ?? remoteId),
                remoteId: Value(remoteId),
                userId: userValue(),
                blockId: Value(
                  blockRemote == null
                      ? existing!.blockId
                      : await _refs.localBlockId(blockRemote),
                ),
                day: Value(day),
                status: Value(
                  PlannerSyncMapper.string(p, 'status') ??
                      existing?.status ??
                      'done',
                ),
                note: Value(PlannerSyncMapper.string(p, 'note')),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(createdAt),
                updatedAt: Value(updatedAt),
                deletedAt: Value(deletedAt),
                version: Value(version),
                lastSyncedAt: Value(lastSyncedAt),
                sourceDeviceId: Value(sourceDeviceId),
              ),
            );
      default:
        throw ArgumentError.value(tableName, 'tableName');
    }
  }

  /// A server delete: the local row is marked deleted (and archived).
  Future<void> markDeleted(
    String tableName,
    String remoteId, {
    required DateTime deletedAt,
    required int version,
    required DateTime lastSyncedAt,
  }) async {
    switch (tableName) {
      case PlannerSyncTables.lifeCategories:
        await (_db.update(
          _db.lifeCategories,
        )..where((r) => r.remoteId.equals(remoteId))).write(
          LifeCategoriesCompanion(
            isArchived: const Value(true),
            deletedAt: Value(deletedAt),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(version),
            lastSyncedAt: Value(lastSyncedAt),
          ),
        );
      case PlannerSyncTables.planBlocks:
        await (_db.update(
          _db.planBlocks,
        )..where((r) => r.remoteId.equals(remoteId))).write(
          PlanBlocksCompanion(
            isArchived: const Value(true),
            deletedAt: Value(deletedAt),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(version),
            lastSyncedAt: Value(lastSyncedAt),
          ),
        );
      case PlannerSyncTables.blockDayStatuses:
        await (_db.update(
          _db.blockDayStatuses,
        )..where((r) => r.remoteId.equals(remoteId))).write(
          BlockDayStatusesCompanion(
            deletedAt: Value(deletedAt),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(version),
            lastSyncedAt: Value(lastSyncedAt),
          ),
        );
      default:
        throw ArgumentError.value(tableName, 'tableName');
    }
  }
}

/// Gives the planner rows that never reached the cloud (made as a guest, or
/// before the planner synced) to [userId] and queues their upload. Deleted
/// rows that never reached the cloud are only attached, not uploaded.
/// Returns how many rows were queued.
Future<int> adoptLocalPlannerRows(
  AppDatabase db,
  SyncOutboxWriter outbox, {
  required String userId,
  required String? deviceId,
}) async {
  final refs = PlannerSyncRefs(db);
  var queued = 0;
  const pending = SyncRecordStatuses.pending;

  final categories =
      await (db.select(db.lifeCategories)..where(
            (r) =>
                r.userId.isNull() |
                r.syncStatus.equals(SyncRecordStatuses.localOnly),
          ))
          .get();
  for (final row in categories) {
    final upload = row.deletedAt == null;
    final updated = row.copyWith(
      userId: Value(userId),
      syncStatus: upload ? pending : row.syncStatus,
      sourceDeviceId: Value(deviceId),
    );
    await db
        .into(db.lifeCategories)
        .insertOnConflictUpdate(updated.toCompanion(false));
    if (!upload) continue;
    await outbox.enqueueOrReplacePendingUpsert(
      tableName: PlannerSyncTables.lifeCategories,
      recordRemoteId: updated.remoteId,
      payloadJson: PlannerSyncMapper.categoryPayload(updated),
      baseVersion: 0,
    );
    queued++;
  }

  final blocks =
      await (db.select(db.planBlocks)..where(
            (r) =>
                r.userId.isNull() |
                r.syncStatus.equals(SyncRecordStatuses.localOnly),
          ))
          .get();
  for (final row in blocks) {
    final upload = row.deletedAt == null;
    final updated = row.copyWith(
      userId: Value(userId),
      syncStatus: upload ? pending : row.syncStatus,
      sourceDeviceId: Value(deviceId),
    );
    await db
        .into(db.planBlocks)
        .insertOnConflictUpdate(updated.toCompanion(false));
    if (!upload) continue;
    await outbox.enqueueOrReplacePendingUpsert(
      tableName: PlannerSyncTables.planBlocks,
      recordRemoteId: updated.remoteId,
      payloadJson: await refs.blockPayload(updated),
      baseVersion: 0,
    );
    queued++;
  }

  final statuses =
      await (db.select(db.blockDayStatuses)..where(
            (r) =>
                r.userId.isNull() |
                r.syncStatus.equals(SyncRecordStatuses.localOnly),
          ))
          .get();
  for (final row in statuses) {
    final upload = row.deletedAt == null;
    final updated = row.copyWith(
      userId: Value(userId),
      syncStatus: upload ? pending : row.syncStatus,
      sourceDeviceId: Value(deviceId),
    );
    await db
        .into(db.blockDayStatuses)
        .insertOnConflictUpdate(updated.toCompanion(false));
    if (!upload) continue;
    await outbox.enqueueOrReplacePendingUpsert(
      tableName: PlannerSyncTables.blockDayStatuses,
      recordRemoteId: updated.remoteId,
      payloadJson: await refs.statusPayload(updated),
      baseVersion: 0,
    );
    queued++;
  }
  return queued;
}
