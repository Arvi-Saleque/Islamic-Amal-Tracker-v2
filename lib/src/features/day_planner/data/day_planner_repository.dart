import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/sync/sync_device_id_service.dart';
import '../../../core/sync/sync_metadata_dao.dart';
import '../../../core/sync/sync_outbox_dao.dart';
import '../../../core/sync/sync_outbox_writer.dart';
import '../../../core/sync/sync_repository_transaction.dart';
import '../../../core/sync/sync_write_identity.dart';
import '../domain/day_plan.dart';
import '../domain/life_category.dart';
import '../domain/plan_block_time.dart';
import '../domain/plan_templates.dart';
import 'sync/planner_sync.dart';

final dayPlannerRepositoryProvider = Provider<DayPlannerRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final metadataDao = SyncMetadataDao(database);
  return DayPlannerRepository(
    database,
    currentUserIdReader: () =>
        metadataDao.getValue(SyncMetadataKeys.currentUserId),
  );
});

/// Day planner storage (schema 29). Every change is written together with
/// its sync upload (phase 1b); for a guest (no attached account) rows stay
/// `local_only` and are adopted on sign-in.
///
/// New categories and blocks get id == remoteId, so a reference (a block's
/// category, a status's block) is the same on every phone.
class DayPlannerRepository {
  DayPlannerRepository(
    this._db, {
    DateTime Function()? clock,
    SyncOutboxWriter? outboxWriter,
    SyncDeviceIdService? deviceIdService,
    Future<String?> Function()? currentUserIdReader,
  }) : _clock = clock ?? DateTime.now,
       _outboxWriter = outboxWriter ?? SyncOutboxWriter(SyncOutboxDao(_db)),
       _deviceIdService =
           deviceIdService ?? SyncDeviceIdService(SyncMetadataDao(_db)),
       _currentUserIdReader = currentUserIdReader ?? _noCurrentUserId,
       _requiresAttachedUserForSync = currentUserIdReader != null,
       _syncTransaction = SyncRepositoryTransaction(_db),
       _refs = PlannerSyncRefs(_db);

  final AppDatabase _db;
  final DateTime Function() _clock;
  final SyncOutboxWriter _outboxWriter;
  final SyncDeviceIdService _deviceIdService;
  final Future<String?> Function() _currentUserIdReader;
  final bool _requiresAttachedUserForSync;
  final SyncRepositoryTransaction _syncTransaction;
  final PlannerSyncRefs _refs;
  static const _uuid = Uuid();

  DateTime get _nowUtc => _clock().toUtc();

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  Future<SyncWriteIdentity> _syncIdentity() => resolveSyncWriteIdentity(
    currentUserIdReader: _currentUserIdReader,
    requiresAttachedUserForSync: _requiresAttachedUserForSync,
    deviceIdService: _deviceIdService,
  );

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
    remoteId: row.remoteId,
    builtinKey: row.builtinKey,
  );

  // Blocks ------------------------------------------------------------------

  /// The user's own blocks (changes of built-in routine times are left out;
  /// the routine time registry shows those).
  Stream<List<PlanBlockRule>> watchRules() =>
      _watchLiveRules((b) => b.builtinKey.isNull());

  /// The user's own blocks and the changes of built-in routine times, for
  /// the routine time registry.
  Stream<List<PlanBlockRule>> watchRoutineTimeRules() => _watchLiveRules();

  Stream<List<PlanBlockRule>> _watchLiveRules([
    Expression<bool> Function($PlanBlocksTable b)? filter,
  ]) {
    final query = _db.select(_db.planBlocks)
      ..where((b) {
        final live = b.deletedAt.isNull() & b.isArchived.equals(false);
        return filter == null ? live : live & filter(b);
      })
      ..orderBy([
        (b) => OrderingTerm.asc(b.sortOrder),
        (b) => OrderingTerm.asc(b.createdAt),
      ]);
    return query.watch().map((rows) => rows.map(ruleFromRow).toList());
  }

  Future<PlanBlockRule?> ruleById(String id) async {
    final row = await _blockRow(id);
    return row == null || row.deletedAt != null ? null : ruleFromRow(row);
  }

  Future<PlanBlock?> _blockRow(String id) => (_db.select(
    _db.planBlocks,
  )..where((b) => b.id.equals(id))).getSingleOrNull();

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
    final identity = await _syncIdentity();
    final trimmedNote = note?.trim();
    final now = _nowUtc;
    final onDate = repeat.onDate == null ? null : _dateOnly(repeat.onDate!);

    return _syncTransaction.runSyncWrite(() async {
      final existing = id == null ? null : await _blockRow(id);
      if (id != null && existing == null) {
        throw StateError('Plan block $id was not found.');
      }

      final PlanBlock row;
      if (existing == null) {
        final newId = _uuid.v4();
        final maxOrder = _db.planBlocks.sortOrder.max();
        final last = await (_db.selectOnly(
          _db.planBlocks,
        )..addColumns([maxOrder])).getSingle();
        row = PlanBlock(
          id: newId,
          remoteId: newId,
          userId: identity.userId,
          title: title.trim(),
          note: trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
          category: category,
          startAnchor: start.anchor.value,
          startMinutes: start.minutes,
          endAnchor: end.anchor.value,
          endMinutes: end.minutes,
          weekdaysMask: repeat.mask,
          onDate: onDate,
          sortOrder: (last.read(maxOrder) ?? -1) + 1,
          isArchived: false,
          syncStatus: identity.syncStatus,
          createdAt: now,
          updatedAt: now,
          version: 1,
          sourceDeviceId: identity.deviceId,
        );
        await _db.into(_db.planBlocks).insert(row);
      } else {
        row = existing.copyWith(
          userId: Value(existing.userId ?? identity.userId),
          title: title.trim(),
          note: Value(
            trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
          ),
          category: category,
          startAnchor: start.anchor.value,
          startMinutes: start.minutes,
          endAnchor: end.anchor.value,
          endMinutes: end.minutes,
          weekdaysMask: repeat.mask,
          onDate: Value(onDate),
          syncStatus: identity.syncStatus,
          updatedAt: now,
          version: existing.version + 1,
          sourceDeviceId: Value(identity.deviceId),
        );
        await _db
            .into(_db.planBlocks)
            .insertOnConflictUpdate(row.toCompanion(false));
      }

      if (identity.shouldEnqueueSync) {
        await _outboxWriter.enqueueUpsert(
          tableName: PlannerSyncTables.planBlocks,
          recordRemoteId: row.remoteId,
          payloadJson: await _refs.blockPayload(row),
          baseVersion: existing == null
              ? 0
              : baseVersionForLocalOnlyRow(
                  syncStatus: existing.syncStatus,
                  version: existing.version,
                ),
        );
      }
      return row.id;
    });
  }

  /// Adds a built-in routine time to the user's routine or changes its
  /// window: the time's own row (`builtin_key`, archived or not) is brought
  /// back and updated, or made when there is none. [title] is stored for
  /// older app versions, which show the row as an ordinary block; this
  /// version always names the time from the translations. Returns the row
  /// id.
  Future<String> pinBuiltinTime({
    required String builtinKey,
    required String title,
    required PlanTimePoint start,
    required PlanTimePoint end,
    required PlanRepeat repeat,
  }) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    final onDate = repeat.onDate == null ? null : _dateOnly(repeat.onDate!);

    return _syncTransaction.runSyncWrite(() async {
      final existing = await _builtinRow(builtinKey);
      final PlanBlock row;
      if (existing == null) {
        final newId = _uuid.v4();
        row = PlanBlock(
          id: newId,
          remoteId: newId,
          userId: identity.userId,
          title: title.trim(),
          category: LifeCategoryDefault.ibadah.key,
          startAnchor: start.anchor.value,
          startMinutes: start.minutes,
          endAnchor: end.anchor.value,
          endMinutes: end.minutes,
          weekdaysMask: repeat.mask,
          onDate: onDate,
          sortOrder: 0,
          isArchived: false,
          builtinKey: builtinKey,
          syncStatus: identity.syncStatus,
          createdAt: now,
          updatedAt: now,
          version: 1,
          sourceDeviceId: identity.deviceId,
        );
        await _db.into(_db.planBlocks).insert(row);
      } else {
        row = existing.copyWith(
          userId: Value(existing.userId ?? identity.userId),
          title: title.trim(),
          startAnchor: start.anchor.value,
          startMinutes: start.minutes,
          endAnchor: end.anchor.value,
          endMinutes: end.minutes,
          weekdaysMask: repeat.mask,
          onDate: Value(onDate),
          isArchived: false,
          syncStatus: identity.syncStatus,
          updatedAt: now,
          version: existing.version + 1,
          sourceDeviceId: Value(identity.deviceId),
        );
        await _db
            .into(_db.planBlocks)
            .insertOnConflictUpdate(row.toCompanion(false));
      }
      if (identity.shouldEnqueueSync) {
        await _outboxWriter.enqueueUpsert(
          tableName: PlannerSyncTables.planBlocks,
          recordRemoteId: row.remoteId,
          payloadJson: await _refs.blockPayload(row),
          baseVersion: existing == null
              ? 0
              : baseVersionForLocalOnlyRow(
                  syncStatus: existing.syncStatus,
                  version: existing.version,
                ),
        );
      }
      return row.id;
    });
  }

  /// Takes a built-in routine time back to its default: its row is archived
  /// (kept, so adding the time again brings the same row back).
  Future<void> unpinBuiltinTime(String builtinKey) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    await _syncTransaction.runSyncWrite(() async {
      final existing = await _builtinRow(builtinKey);
      if (existing == null || existing.isArchived) return;
      final row = existing.copyWith(
        userId: Value(existing.userId ?? identity.userId),
        isArchived: true,
        syncStatus: identity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(identity.deviceId),
      );
      await _db
          .into(_db.planBlocks)
          .insertOnConflictUpdate(row.toCompanion(false));
      if (identity.shouldEnqueueSync) {
        await _outboxWriter.enqueueUpsert(
          tableName: PlannerSyncTables.planBlocks,
          recordRemoteId: row.remoteId,
          payloadJson: await _refs.blockPayload(row),
          baseVersion: baseVersionForLocalOnlyRow(
            syncStatus: existing.syncStatus,
            version: existing.version,
          ),
        );
      }
    });
  }

  /// Whether a live block with [block]'s name (in either language) and the
  /// same start and end already exists.
  Future<bool> _hasSameTemplateBlock(PlanTemplateBlock block) async {
    final titles = {block.titleBn.trim(), block.titleEn.trim()};
    final row =
        await (_db.select(_db.planBlocks)
              ..where(
                (b) =>
                    b.deletedAt.isNull() &
                    b.isArchived.equals(false) &
                    b.title.isIn(titles) &
                    b.startAnchor.equals(block.start.anchor.value) &
                    b.startMinutes.equals(block.start.minutes) &
                    b.endAnchor.equals(block.end.anchor.value) &
                    b.endMinutes.equals(block.end.minutes),
              )
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  /// The live row of a built-in routine time, archived or not.
  Future<PlanBlock?> _builtinRow(String builtinKey) =>
      (_db.select(_db.planBlocks)
            ..where(
              (b) => b.builtinKey.equals(builtinKey) & b.deletedAt.isNull(),
            )
            ..limit(1))
          .getSingleOrNull();

  /// Saves the picked blocks of a template, titled in [locale]: ordinary
  /// new blocks, and for a built-in routine time block that time added to
  /// the routine with the template's window (left as it is when the user
  /// already has it). Existing blocks are left as they are. Returns the
  /// ids written.
  Future<List<String>> addTemplateBlocks(
    Iterable<PlanTemplateBlock> blocks, {
    required String locale,
  }) async {
    final ids = <String>[];
    for (final block in blocks) {
      final builtinKey = block.builtinKey;
      if (builtinKey != null) {
        final existing = await _builtinRow(builtinKey);
        if (existing != null && !existing.isArchived) continue;
        ids.add(
          await pinBuiltinTime(
            builtinKey: builtinKey,
            title: block.title(locale),
            start: block.start,
            end: block.end,
            repeat: block.repeat,
          ),
        );
        continue;
      }
      // The same template time added again (a template picked twice): it
      // is already there, so it is not added a second time (the plan grew
      // past 24 hours with "খাওয়া ও বিশ্রাম" three times).
      if (await _hasSameTemplateBlock(block)) continue;
      ids.add(
        await saveBlock(
          title: block.title(locale),
          category: block.category.key,
          start: block.start,
          end: block.end,
          repeat: block.repeat,
        ),
      );
    }
    return ids;
  }

  /// Soft delete; the block's past statuses stay.
  Future<void> deleteBlock(String id) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    await _syncTransaction.runSyncWrite(() async {
      final existing = await _blockRow(id);
      if (existing == null || existing.deletedAt != null) return;
      final neverUploaded = existing.syncStatus == SyncRecordStatuses.localOnly;
      final row = existing.copyWith(
        userId: Value(existing.userId ?? identity.userId),
        isArchived: true,
        deletedAt: Value(now),
        // Nothing to delete in the cloud: the row stays local only, so it
        // is neither uploaded later nor counted as unsynced work.
        syncStatus: neverUploaded
            ? SyncRecordStatuses.localOnly
            : identity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(identity.deviceId),
      );
      await _db
          .into(_db.planBlocks)
          .insertOnConflictUpdate(row.toCompanion(false));
      if (identity.shouldEnqueueSync && !neverUploaded) {
        await _outboxWriter.enqueueDelete(
          tableName: PlannerSyncTables.planBlocks,
          recordRemoteId: row.remoteId,
          payloadJson: await _refs.blockPayload(row),
          baseVersion: existing.version,
        );
      }
    });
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
    final identity = await _syncIdentity();
    final date = _dateOnly(day);
    final now = _nowUtc;
    await _syncTransaction.runSyncWrite(() async {
      final existing =
          await (_db.select(_db.blockDayStatuses)..where(
                (s) =>
                    s.blockId.equals(blockId) & s.day.isCalendarDayValue(date),
              ))
              .getSingleOrNull();

      if (existing == null) {
        if (state == null) return;
        final newId = _uuid.v4();
        final row = BlockDayStatus(
          id: newId,
          remoteId: newId,
          userId: identity.userId,
          blockId: blockId,
          day: date,
          status: state.value,
          syncStatus: identity.syncStatus,
          createdAt: now,
          updatedAt: now,
          version: 1,
          sourceDeviceId: identity.deviceId,
        );
        await _db.into(_db.blockDayStatuses).insert(row);
        if (identity.shouldEnqueueSync) {
          await _outboxWriter.enqueueUpsert(
            tableName: PlannerSyncTables.blockDayStatuses,
            recordRemoteId: row.remoteId,
            payloadJson: await _refs.statusPayload(row),
            baseVersion: 0,
          );
        }
        return;
      }

      final clearing = state == null;
      if (clearing && existing.deletedAt != null) return;
      final neverUploaded = existing.syncStatus == SyncRecordStatuses.localOnly;
      final row = existing.copyWith(
        userId: Value(existing.userId ?? identity.userId),
        status: state?.value ?? existing.status,
        deletedAt: Value(clearing ? now : null),
        syncStatus: clearing && neverUploaded
            ? SyncRecordStatuses.localOnly
            : identity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(identity.deviceId),
      );
      await _db
          .into(_db.blockDayStatuses)
          .insertOnConflictUpdate(row.toCompanion(false));
      if (!identity.shouldEnqueueSync) return;
      final baseVersion = baseVersionForLocalOnlyRow(
        syncStatus: existing.syncStatus,
        version: existing.version,
      );
      if (clearing) {
        if (neverUploaded) return;
        await _outboxWriter.enqueueDelete(
          tableName: PlannerSyncTables.blockDayStatuses,
          recordRemoteId: row.remoteId,
          payloadJson: await _refs.statusPayload(row),
          baseVersion: baseVersion,
        );
      } else {
        await _outboxWriter.enqueueUpsert(
          tableName: PlannerSyncTables.blockDayStatuses,
          recordRemoteId: row.remoteId,
          payloadJson: await _refs.statusPayload(row),
          baseVersion: baseVersion,
        );
      }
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

  Future<LifeCategory?> _categoryRow(String id) => (_db.select(
    _db.lifeCategories,
  )..where((c) => c.id.equals(id))).getSingleOrNull();

  Future<String> addCategory({
    required String name,
    required String iconKey,
    required String colorKey,
  }) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    return _syncTransaction.runSyncWrite(() async {
      final id = _uuid.v4();
      final maxOrder = _db.lifeCategories.sortOrder.max();
      final last = await (_db.selectOnly(
        _db.lifeCategories,
      )..addColumns([maxOrder])).getSingle();
      final row = LifeCategory(
        id: id,
        remoteId: id,
        userId: identity.userId,
        name: name.trim(),
        iconKey: iconKey,
        colorKey: colorKey,
        sortOrder: (last.read(maxOrder) ?? -1) + 1,
        isArchived: false,
        syncStatus: identity.syncStatus,
        createdAt: now,
        updatedAt: now,
        version: 1,
        sourceDeviceId: identity.deviceId,
      );
      await _db.into(_db.lifeCategories).insert(row);
      if (identity.shouldEnqueueSync) {
        await _outboxWriter.enqueueUpsert(
          tableName: PlannerSyncTables.lifeCategories,
          recordRemoteId: row.remoteId,
          payloadJson: PlannerSyncMapper.categoryPayload(row),
          baseVersion: 0,
        );
      }
      return id;
    });
  }

  Future<void> updateCategory(
    String id, {
    required String name,
    required String iconKey,
    required String colorKey,
  }) => _changeCategory(
    id,
    (row) =>
        row.copyWith(name: name.trim(), iconKey: iconKey, colorKey: colorKey),
  );

  /// Hides the category from pickers; blocks that use it keep its name.
  Future<void> archiveCategory(String id) =>
      _changeCategory(id, (row) => row.copyWith(isArchived: true));

  Future<void> _changeCategory(
    String id,
    LifeCategory Function(LifeCategory row) change,
  ) async {
    final identity = await _syncIdentity();
    final now = _nowUtc;
    await _syncTransaction.runSyncWrite(() async {
      final existing = await _categoryRow(id);
      if (existing == null || existing.deletedAt != null) return;
      final row = change(existing).copyWith(
        userId: Value(existing.userId ?? identity.userId),
        syncStatus: identity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(identity.deviceId),
      );
      await _db
          .into(_db.lifeCategories)
          .insertOnConflictUpdate(row.toCompanion(false));
      if (identity.shouldEnqueueSync) {
        await _outboxWriter.enqueueUpsert(
          tableName: PlannerSyncTables.lifeCategories,
          recordRemoteId: row.remoteId,
          payloadJson: PlannerSyncMapper.categoryPayload(row),
          baseVersion: baseVersionForLocalOnlyRow(
            syncStatus: existing.syncStatus,
            version: existing.version,
          ),
        );
      }
    });
  }
}

Future<String?> _noCurrentUserId() async => null;
