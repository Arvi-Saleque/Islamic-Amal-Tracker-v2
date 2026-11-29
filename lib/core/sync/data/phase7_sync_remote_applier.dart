import 'dart:convert';

import 'package:uuid/uuid.dart';
import 'package:drift/drift.dart';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../domain/device_only_settings.dart';
import '../domain/item_metadata_sync.dart';
import '../domain/phase7_pull_tables.dart';
import '../domain/sync_enums.dart';
import '../domain/sync_pull_models.dart';
import '../domain/sync_table_names.dart';
import '../../../src/features/day_planner/data/sync/planner_sync.dart';
import '../../../src/features/goals/data/sync/goals_sync.dart';
import '../../../src/features/dua/data/sync/dua_user_state_sync_mapper.dart';
import '../../../src/features/prayer/data/sync/prayer_sync_mapper.dart';
import '../../../src/features/prayer/data/sync/kaza_sync_mapper.dart';
import '../../../src/features/reminders/data/sync/reminder_sync_mapper.dart';
import '../../../src/features/settings/data/sync/settings_sync_mapper.dart';
import '../../../src/core/sync/sync_outbox_dao.dart';
import '../../../src/core/sync/sync_outbox_writer.dart';
import '../../../src/features/tracker/data/sync/daily_amal_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/dhikr_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/reading_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/reflection_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/tracker_sync_mapper.dart';
import '../../../src/core/sync/local_sync_table_mapping.dart';

/// A pulled row whose parent (tracker item, category) is not on this phone
/// yet. The applier keeps such rows aside and tries them again with later
/// pages, instead of failing the whole page (which kept the pull cursor in
/// place, so sync stayed broken until reinstall).
final class SyncMissingParentException extends FormatException {
  const SyncMissingParentException(super.message, [super.source]);
}

final class Phase7SyncRemoteApplier {
  const Phase7SyncRemoteApplier(
    this._database, {
    this.duaUserStateMapper = const DuaUserStateSyncMapper(),
  });

  static const protectedRemoteChangeMetadataKey =
      'phase7_pull_protected_remote_change';

  final AppDatabase _database;
  final DuaUserStateSyncMapper duaUserStateMapper;

  /// Pulled rows waiting for their parent (see [SyncMissingParentException]):
  /// a JSON list of `{"change": SyncPullChange.toJson(), "deferredAt": iso}`.
  static const deferredChangesMetadataKey = 'phase7_pull_deferred_changes';

  /// A row still waiting after this long is dropped (its parent was deleted
  /// on the server, or never existed).
  static const deferredChangeMaxAge = Duration(days: 60);

  /// At most this many waiting rows are kept (the newest).
  static const deferredChangeMaxCount = 1000;

  Future<void> applyChanges(
    List<SyncPullChange> changes, {
    required DateTime lastSyncedAt,
  }) async {
    await _repairBlankReadingLogIds();
    final now = DateTime.now().toUtc();
    final waiting = await _readDeferredChanges();

    // Rows kept aside earlier go in with this page, so a parent that came
    // now is applied first (table order). A newer copy of the same row in
    // this page replaces the old one.
    final inPage = <String, int>{
      for (final change in changes) _deferredKey(change): change.serverVersion,
    };
    final retried = <_DeferredChange>[
      for (final entry in waiting)
        if ((inPage[_deferredKey(entry.change)] ?? -1) <
                entry.change.serverVersion &&
            now.difference(entry.deferredAt) <= deferredChangeMaxAge)
          entry,
    ];
    final deferredAt = <String, DateTime>{
      for (final entry in retried) _deferredKey(entry.change): entry.deferredAt,
    };

    final ordered = [...changes, for (final entry in retried) entry.change]
      ..sort((a, b) {
        final tableCompare = Phase7PullTables.applyPriority(
          a.tableName,
        ).compareTo(Phase7PullTables.applyPriority(b.tableName));
        if (tableCompare != 0) return tableCompare;
        return a.serverVersion.compareTo(b.serverVersion);
      });

    final stillWaiting = <_DeferredChange>[];
    for (final change in ordered) {
      try {
        await _applyChange(change, lastSyncedAt: lastSyncedAt);
      } on SyncMissingParentException {
        stillWaiting.add(
          _DeferredChange(change, deferredAt[_deferredKey(change)] ?? now),
        );
      }
    }

    if (waiting.isNotEmpty || stillWaiting.isNotEmpty) {
      await _writeDeferredChanges(stillWaiting);
    }
  }

  static String _deferredKey(SyncPullChange change) =>
      '${change.tableName}/${change.remoteId}';

  Future<List<_DeferredChange>> _readDeferredChanges() async {
    final row =
        await (_database.select(_database.syncMetadata)
              ..where((row) => row.key.equals(deferredChangesMetadataKey)))
            .getSingleOrNull();
    final raw = row?.value;
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in list)
          if (item is Map)
            _DeferredChange(
              SyncPullChange.fromJson(
                Map<String, dynamic>.from(item['change'] as Map),
              ),
              DateTime.parse(item['deferredAt'] as String).toUtc(),
            ),
      ];
    } catch (_) {
      // A broken list must not block sync; start over.
      return const [];
    }
  }

  Future<void> _writeDeferredChanges(List<_DeferredChange> entries) async {
    if (entries.isEmpty) {
      await (_database.delete(
        _database.syncMetadata,
      )..where((row) => row.key.equals(deferredChangesMetadataKey))).go();
      return;
    }
    final kept = entries.length <= deferredChangeMaxCount
        ? entries
        : (entries.toList()
                ..sort((a, b) => b.deferredAt.compareTo(a.deferredAt)))
              .take(deferredChangeMaxCount)
              .toList();
    await _database
        .into(_database.syncMetadata)
        .insertOnConflictUpdate(
          SyncMetadataCompanion.insert(
            key: deferredChangesMetadataKey,
            value: Value(
              jsonEncode([
                for (final entry in kept)
                  {
                    'change': entry.change.toJson(),
                    'deferredAt': entry.deferredAt.toIso8601String(),
                  },
              ]),
            ),
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
  }

  Future<void> _applyChange(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) {
    return switch (change.tableName) {
      SyncTableNames.appSettings => _applyAppSetting(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.trackerCategories => _applyTrackerCategory(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.trackerItems ||
      SyncTableNames.dhikrItems ||
      SyncTableNames.readingItems => _applyTrackerItem(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.dailyAmalLogs => _applyDailyAmalLog(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.dhikrLogs => _applyDhikrLog(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.readingLogs => _applyReadingLog(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.reflectionLogs => _applyReflectionLog(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.prayerLogs => _applyPrayerLog(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.kazaTrackers => _applyKazaTracker(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.kazaLogs => _applyKazaLog(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.reminderCategories => _applyReminderCategory(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.reminderRules => _applyReminderRule(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.duaUserStates => _applyDuaUserState(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.lifeCategories ||
      SyncTableNames.planBlocks ||
      SyncTableNames.blockDayStatuses => _applyPlannerRow(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      SyncTableNames.goals ||
      SyncTableNames.goalMilestones ||
      SyncTableNames.planTasks ||
      SyncTableNames.weeklyReviews ||
      SyncTableNames.focusSessions => _applyGoalRow(
        change,
        lastSyncedAt: lastSyncedAt,
      ),
      _ => throw ArgumentError.value(
        change.tableName,
        'tableName',
        'Table is not allowed in Backend Phase 7 pull sync.',
      ),
    };
  }

  Future<void> _applyAppSetting(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findAppSettingByRemoteId(change.remoteId);
    // The app language stays on each phone (deviceOnlySettingKeys).
    if (isDeviceOnlySetting(existing?.key) ||
        isDeviceOnlySetting(_stringValue(change.payload, 'key'))) {
      return;
    }
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.appSettings,
        )..where((row) => row.remoteId.equals(change.remoteId))).write(
          AppSettingsCompanion(
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    final key = _requiredString(change.payload, 'key');
    final value = _stringValue(change.payload, 'value') ?? '';
    final companion = AppSettingsCompanion(
      remoteId: Value(change.remoteId),
      userId: Value(_stringValue(change.payload, 'user_id')),
      value: Value(value),
      syncStatus: const Value(SyncRecordStatuses.synced),
      createdAt: Value(_dateValue(change.payload, 'created_at')),
      updatedAt: Value(_dateValue(change.payload, 'updated_at')),
      deletedAt: Value(change.deletedAt),
      version: Value(change.version),
      lastSyncedAt: Value(effectiveLastSyncedAt),
      sourceDeviceId: Value(_stringValue(change.payload, 'source_device_id')),
    );

    if (existing != null) {
      if (!_canApplyRemote(existing.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
        return;
      }
      await (_database.update(
        _database.appSettings,
      )..where((row) => row.remoteId.equals(change.remoteId))).write(companion);
      return;
    }

    final keyCollision = await _findAppSettingByKey(key);
    if (keyCollision != null) {
      if (!_canApplyRemote(keyCollision.syncStatus) &&
          _isUnpushedCopyOf(keyCollision, change)) {
        await _adoptServerSettingIdentity(
          keyCollision,
          change,
          lastSyncedAt: effectiveLastSyncedAt,
        );
        return;
      }
      if (!_canApplyRemote(keyCollision.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: keyCollision.syncStatus,
        );
        return;
      }
      await (_database.update(
        _database.appSettings,
      )..where((row) => row.key.equals(key))).write(companion);
      return;
    }

    await _database
        .into(_database.appSettings)
        .insert(
          AppSettingsCompanion.insert(key: key, value: value).copyWith(
            remoteId: Value(change.remoteId),
            userId: Value(_stringValue(change.payload, 'user_id')),
            syncStatus: const Value(SyncRecordStatuses.synced),
            createdAt: Value(_dateValue(change.payload, 'created_at')),
            updatedAt: Value(_dateValue(change.payload, 'updated_at')),
            deletedAt: Value(change.deletedAt),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
            sourceDeviceId: Value(
              _stringValue(change.payload, 'source_device_id'),
            ),
          ),
        );
  }

  /// The local row was made on this phone for a key that another phone
  /// already pushed: it was never synced and has its own remote id. The
  /// server keeps one row per (user, key), so its push is refused forever.
  bool _isUnpushedCopyOf(AppSetting local, SyncPullChange change) =>
      local.remoteId != change.remoteId && local.lastSyncedAt == null;

  /// Takes over the server row's id and version but keeps this phone's value
  /// (the newer edit) and pushes it again against that version, replacing
  /// the refused operations.
  Future<void> _adoptServerSettingIdentity(
    AppSetting local,
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    await (_database.delete(_database.syncOutbox)..where(
          (op) =>
              op.recordTableName.equals(SyncTableNames.appSettings) &
              op.recordRemoteId.equals(local.remoteId) &
              op.status.equals(SyncOutboxStatuses.syncing).not(),
        ))
        .go();

    final adopted = local.copyWith(
      remoteId: change.remoteId,
      userId: Value(_stringValue(change.payload, 'user_id') ?? local.userId),
      version: change.version,
      syncStatus: SyncRecordStatuses.pending,
      deletedAt: const Value(null),
    );
    await (_database.update(_database.appSettings)
          ..where((row) => row.key.equals(local.key)))
        .write(adopted.toCompanion(false));

    await SyncOutboxWriter(SyncOutboxDao(_database)).enqueueUpsert(
      tableName: SyncTableNames.appSettings,
      recordRemoteId: adopted.remoteId,
      payloadJson: const SettingsSyncMapper().toPayload(adopted),
      baseVersion: change.version,
    );
  }

  Future<void> _applyTrackerCategory(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findTrackerCategoryByRemoteId(change.remoteId);
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.trackerCategories,
        )..where((row) => row.remoteId.equals(change.remoteId))).write(
          TrackerCategoriesCompanion(
            isArchived: const Value(true),
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    final companion = TrackerCategoriesCompanion(
      remoteId: Value(change.remoteId),
      userId: Value(_stringValue(change.payload, 'user_id')),
      section: Value(_stringValue(change.payload, 'section') ?? 'daily_amal'),
      name: Value(_requiredString(change.payload, 'name')),
      description: Value(_stringValue(change.payload, 'description')),
      iconKey: Value(_stringValue(change.payload, 'icon_key') ?? 'category'),
      colorToken: Value(
        _stringValue(change.payload, 'color_token') ??
            _stringValue(change.payload, 'color_key') ??
            'amal',
      ),
      sortOrder: Value(_intValue(change.payload, 'sort_order') ?? 0),
      isDefault: Value(_boolValue(change.payload, 'is_default') ?? false),
      isArchived: Value(
        change.deletedAt != null ||
            (_boolValue(change.payload, 'is_archived') ?? false),
      ),
      syncStatus: const Value(SyncRecordStatuses.synced),
      createdAt: Value(_dateValue(change.payload, 'created_at')),
      updatedAt: Value(_dateValue(change.payload, 'updated_at')),
      deletedAt: Value(change.deletedAt),
      version: Value(change.version),
      lastSyncedAt: Value(effectiveLastSyncedAt),
      sourceDeviceId: Value(_stringValue(change.payload, 'source_device_id')),
    );

    if (existing != null) {
      if (!_canApplyRemote(existing.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
        return;
      }
      await (_database.update(
        _database.trackerCategories,
      )..where((row) => row.remoteId.equals(change.remoteId))).write(companion);
      return;
    }

    await _database
        .into(_database.trackerCategories)
        .insert(
          TrackerCategoriesCompanion.insert(
            id: change.remoteId,
            section: _stringValue(change.payload, 'section') ?? 'daily_amal',
            name: _requiredString(change.payload, 'name'),
            iconKey: _stringValue(change.payload, 'icon_key') ?? 'category',
            colorToken:
                _stringValue(change.payload, 'color_token') ??
                _stringValue(change.payload, 'color_key') ??
                'amal',
            sortOrder: _intValue(change.payload, 'sort_order') ?? 0,
          ).copyWith(
            remoteId: Value(change.remoteId),
            userId: Value(_stringValue(change.payload, 'user_id')),
            description: Value(_stringValue(change.payload, 'description')),
            isDefault: Value(_boolValue(change.payload, 'is_default') ?? false),
            isArchived: Value(
              change.deletedAt != null ||
                  (_boolValue(change.payload, 'is_archived') ?? false),
            ),
            syncStatus: const Value(SyncRecordStatuses.synced),
            createdAt: Value(_dateValue(change.payload, 'created_at')),
            updatedAt: Value(_dateValue(change.payload, 'updated_at')),
            deletedAt: Value(change.deletedAt),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
            sourceDeviceId: Value(
              _stringValue(change.payload, 'source_device_id'),
            ),
          ),
        );
  }

  Future<void> _applyTrackerItem(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findTrackerItemByRemoteId(change.remoteId);
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.trackerItems,
        )..where((row) => row.remoteId.equals(change.remoteId))).write(
          TrackerItemsCompanion(
            isArchived: const Value(true),
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    if (existing != null && !_canApplyRemote(existing.syncStatus)) {
      await _recordProtectedRemoteChange(
        change,
        localSyncStatus: existing.syncStatus,
      );
      return;
    }

    final categoryId = await _resolveCategoryId(
      change.payload,
      fallbackLocalId: existing?.categoryId,
    );
    // Never `{}` over the phone's metadata (CLAUDE.md section 82): read it
    // from metadata_json or what older builds sent, merged with the
    // phone's.
    final metadataJson = ItemMetadataSync.merge(
      existing?.metadataJson,
      ItemMetadataSync.fromRemote(change.payload, tableName: change.tableName),
    );
    final companion = TrackerItemsCompanion(
      remoteId: Value(change.remoteId),
      userId: Value(_stringValue(change.payload, 'user_id')),
      section: Value(_stringValue(change.payload, 'section') ?? 'daily_amal'),
      categoryId: Value(categoryId),
      title: Value(_requiredString(change.payload, 'title')),
      description: Value(_stringValue(change.payload, 'description')),
      trackerType: Value(
        _stringValue(change.payload, 'tracker_type') ??
            _stringValue(change.payload, 'tracking_type') ??
            'boolean',
      ),
      targetValue: Value(
        _doubleValue(change.payload, 'target_value') ??
            _doubleValue(change.payload, 'target_count') ??
            _doubleValue(change.payload, 'target_amount'),
      ),
      unit: Value(_stringValue(change.payload, 'unit')),
      iconKey: Value(_stringValue(change.payload, 'icon_key') ?? 'checklist'),
      colorToken: Value(_stringValue(change.payload, 'color_token') ?? 'amal'),
      sortOrder: Value(_intValue(change.payload, 'sort_order') ?? 0),
      isDefault: Value(_boolValue(change.payload, 'is_default') ?? false),
      isFavorite: Value(_boolValue(change.payload, 'is_favorite') ?? false),
      isArchived: Value(
        change.deletedAt != null ||
            (_boolValue(change.payload, 'is_archived') ?? false) ||
            (_boolValue(change.payload, 'is_active') == false),
      ),
      reminderEnabled: Value(
        _boolValue(change.payload, 'reminder_enabled') ?? false,
      ),
      routineSlot: Value(_stringValue(change.payload, 'routine_slot')),
      metadataJson: Value(metadataJson),
      syncStatus: const Value(SyncRecordStatuses.synced),
      createdAt: Value(_dateValue(change.payload, 'created_at')),
      updatedAt: Value(_dateValue(change.payload, 'updated_at')),
      deletedAt: Value(change.deletedAt),
      version: Value(change.version),
      lastSyncedAt: Value(effectiveLastSyncedAt),
      sourceDeviceId: Value(_stringValue(change.payload, 'source_device_id')),
    );

    if (existing != null) {
      await (_database.update(
        _database.trackerItems,
      )..where((row) => row.remoteId.equals(change.remoteId))).write(companion);
      await _pushMetadataTheServerLacks(change, existing: existing);
      return;
    }

    await _database
        .into(_database.trackerItems)
        .insert(
          TrackerItemsCompanion.insert(
            id: change.remoteId,
            section: _stringValue(change.payload, 'section') ?? 'daily_amal',
            categoryId: categoryId,
            title: _requiredString(change.payload, 'title'),
            trackerType:
                _stringValue(change.payload, 'tracker_type') ??
                _stringValue(change.payload, 'tracking_type') ??
                'boolean',
            iconKey: _stringValue(change.payload, 'icon_key') ?? 'checklist',
            colorToken: _stringValue(change.payload, 'color_token') ?? 'amal',
            sortOrder: _intValue(change.payload, 'sort_order') ?? 0,
          ).copyWith(
            remoteId: Value(change.remoteId),
            userId: Value(_stringValue(change.payload, 'user_id')),
            description: Value(_stringValue(change.payload, 'description')),
            targetValue: Value(
              _doubleValue(change.payload, 'target_value') ??
                  _doubleValue(change.payload, 'target_count') ??
                  _doubleValue(change.payload, 'target_amount'),
            ),
            unit: Value(_stringValue(change.payload, 'unit')),
            isDefault: Value(_boolValue(change.payload, 'is_default') ?? false),
            isFavorite: Value(
              _boolValue(change.payload, 'is_favorite') ?? false,
            ),
            isArchived: Value(
              change.deletedAt != null ||
                  (_boolValue(change.payload, 'is_archived') ?? false) ||
                  (_boolValue(change.payload, 'is_active') == false),
            ),
            reminderEnabled: Value(
              _boolValue(change.payload, 'reminder_enabled') ?? false,
            ),
            routineSlot: Value(_stringValue(change.payload, 'routine_slot')),
            metadataJson: Value(metadataJson),
            syncStatus: const Value(SyncRecordStatuses.synced),
            createdAt: Value(_dateValue(change.payload, 'created_at')),
            updatedAt: Value(_dateValue(change.payload, 'updated_at')),
            deletedAt: Value(change.deletedAt),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
            sourceDeviceId: Value(
              _stringValue(change.payload, 'source_device_id'),
            ),
          ),
        );
  }

  /// The server row has no `metadata_json` (an older build pushed it) but
  /// this phone has the item's metadata: push it back, so the server and
  /// every phone that restores from it have it again (CLAUDE.md section 82).
  /// It stops by itself: the pushed row carries the metadata, so the next
  /// pull of it does not come here.
  Future<void> _pushMetadataTheServerLacks(
    SyncPullChange change, {
    required TrackerItem existing,
  }) async {
    if (change.deletedAt != null) return;
    if (ItemMetadataSync.decode(change.payload['metadata_json']).isNotEmpty) {
      return;
    }
    if (ItemMetadataSync.decode(existing.metadataJson).isEmpty) return;
    final row = await _findTrackerItemByRemoteId(change.remoteId);
    if (row == null || row.deletedAt != null) return;
    if (ItemMetadataSync.decode(row.metadataJson).isEmpty) return;

    final healed = row.copyWith(
      version: change.version + 1,
      syncStatus: SyncRecordStatuses.pending,
      updatedAt: DateTime.now().toUtc(),
    );
    await (_database.update(_database.trackerItems)
          ..where((item) => item.remoteId.equals(change.remoteId)))
        .write(healed.toCompanion(false));

    final category = await (_database.select(
      _database.trackerCategories,
    )..where((item) => item.id.equals(healed.categoryId))).getSingleOrNull();
    final categoryRemoteId = category?.remoteId;
    final tableName = LocalSyncTableMappings.logicalWireNameForTrackerSection(
      healed.section,
    );
    final payload = switch (tableName) {
      SyncTableNames.dhikrItems => const DhikrSyncMapper().itemToPayload(
        healed,
        categoryRemoteId: categoryRemoteId,
      ),
      SyncTableNames.readingItems => const ReadingSyncMapper().itemToPayload(
        healed,
        categoryRemoteId: categoryRemoteId,
      ),
      _ => const TrackerSyncMapper().itemToPayload(
        healed,
        categoryRemoteId: categoryRemoteId,
      ),
    };
    await SyncOutboxWriter(SyncOutboxDao(_database)).enqueueUpsert(
      tableName: tableName,
      recordRemoteId: healed.remoteId,
      payloadJson: payload,
      baseVersion: change.version,
    );
  }

  Future<void> _applyDailyAmalLog(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findDailyAmalLogByRemoteId(change.remoteId);
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.dailyAmalLogs,
        )..where((row) => row.remoteId.equals(change.remoteId))).write(
          DailyAmalLogsCompanion(
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    final trackerItemId = await _resolveTrackerItemId(
      change.payload,
      fallbackLocalId: existing?.trackerItemId,
    );
    final companion = const DailyAmalSyncMapper()
        .payloadToCompanion(change.payload, trackerItemLocalId: trackerItemId)
        .copyWith(
          syncStatus: const Value(SyncRecordStatuses.synced),
          lastSyncedAt: Value(effectiveLastSyncedAt),
        );

    if (existing != null) {
      if (!_canApplyRemote(existing.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
        return;
      }
      await (_database.update(
        _database.dailyAmalLogs,
      )..where((row) => row.remoteId.equals(change.remoteId))).write(companion);
      return;
    }

    final logDate = _dateValue(change.payload, 'local_date');
    final duplicate = await _findDailyAmalLogByItemAndDate(
      trackerItemId: trackerItemId,
      logDate: logDate,
    );
    if (duplicate != null) {
      if (!_canApplyRemote(duplicate.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: duplicate.syncStatus,
        );
        return;
      }
      await (_database.update(
        _database.dailyAmalLogs,
      )..where((row) => row.id.equals(duplicate.id))).write(companion);
      return;
    }

    await _database.into(_database.dailyAmalLogs).insert(companion);
  }

  Future<void> _applyPrayerLog(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findPrayerLogByRemoteId(change.remoteId);
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.prayerLogs,
        )..where((row) => row.remoteId.equals(change.remoteId))).write(
          PrayerLogsCompanion(
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    final mapper = const PrayerSyncMapper();
    final companion = mapper
        .payloadToCompanion(change.payload)
        .copyWith(
          syncStatus: const Value(SyncRecordStatuses.synced),
          lastSyncedAt: Value(effectiveLastSyncedAt),
        );

    if (existing != null) {
      if (!_canApplyRemote(existing.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
        return;
      }
      await (_database.update(_database.prayerLogs)
            ..where((row) => row.remoteId.equals(change.remoteId)))
          .write(companion.copyWith(id: const Value.absent()));
      return;
    }

    final prayerDate = _dateValue(change.payload, 'local_date');
    final prayerName = _requiredString(change.payload, 'prayer_key');
    final duplicate = await _findPrayerLogByDateAndName(
      prayerDate: prayerDate,
      prayerName: prayerName,
    );
    if (duplicate != null) {
      if (!_canApplyRemote(duplicate.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: duplicate.syncStatus,
        );
        return;
      }
      await (_database.update(_database.prayerLogs)
            ..where((row) => row.id.equals(duplicate.id)))
          .write(companion.copyWith(id: const Value.absent()));
      return;
    }

    await _database.into(_database.prayerLogs).insert(companion);
  }

  Future<void> _applyDhikrLog(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findDhikrLogByRemoteId(change.remoteId);
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.dhikrLogs,
        )..where((row) => row.remoteId.equals(change.remoteId))).write(
          DhikrLogsCompanion(
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    final trackerItemId = await _resolveTrackerItemId(
      change.payload,
      fallbackLocalId: existing?.trackerItemId,
    );
    final companion = const DhikrSyncMapper()
        .payloadToCompanion(change.payload, trackerItemLocalId: trackerItemId)
        .copyWith(
          syncStatus: const Value(SyncRecordStatuses.synced),
          lastSyncedAt: Value(effectiveLastSyncedAt),
        );

    if (existing != null) {
      if (!_canApplyRemote(existing.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
        return;
      }
      await (_database.update(
        _database.dhikrLogs,
      )..where((row) => row.remoteId.equals(change.remoteId))).write(companion);
      return;
    }

    final logDate = _dateValue(
      change.payload,
      change.payload.containsKey('local_date') ? 'local_date' : 'log_date',
    );
    final duplicate = await _findDhikrLogByItemAndDate(
      trackerItemId: trackerItemId,
      logDate: logDate,
    );
    if (duplicate != null) {
      if (!_canApplyRemote(duplicate.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: duplicate.syncStatus,
        );
        return;
      }
      await (_database.update(
        _database.dhikrLogs,
      )..where((row) => row.id.equals(duplicate.id))).write(companion);
      return;
    }

    await _database.into(_database.dhikrLogs).insert(companion);
  }

  /// Builds before 2.3.6 could leave a reading log with an empty id (pulled
  /// in, or updated from the server). The next one then failed on
  /// reading_logs.id and stopped every pull. Such a row takes its server id;
  /// nothing points at reading_logs.id (the outbox uses remote ids).
  Future<void> _repairBlankReadingLogIds() {
    return _database.customStatement(
      "UPDATE reading_logs SET id = remote_id "
      "WHERE id = '' AND remote_id <> '' "
      "AND NOT EXISTS (SELECT 1 FROM reading_logs other "
      "WHERE other.id = reading_logs.remote_id)",
    );
  }

  Future<void> _applyReadingLog(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findReadingLogByRemoteId(change.remoteId);
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.readingLogs,
        )..where((row) => row.remoteId.equals(change.remoteId))).write(
          ReadingLogsCompanion(
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    final trackerItemId = await _resolveTrackerItemId(
      change.payload,
      fallbackLocalId: existing?.trackerItemId,
    );
    final companion = const ReadingSyncMapper()
        .payloadToCompanion(change.payload, trackerItemLocalId: trackerItemId)
        .copyWith(
          syncStatus: const Value(SyncRecordStatuses.synced),
          lastSyncedAt: Value(effectiveLastSyncedAt),
        );

    if (existing != null) {
      if (!_canApplyRemote(existing.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
        return;
      }
      await (_database.update(_database.readingLogs)
            ..where((row) => row.remoteId.equals(change.remoteId)))
          .write(companion.copyWith(id: const Value.absent()));
      return;
    }

    final logDate = _dateValue(
      change.payload,
      change.payload.containsKey('local_date') ? 'local_date' : 'log_date',
    );
    final duplicate = await _findReadingLogByItemAndDate(
      trackerItemId: trackerItemId,
      logDate: logDate,
    );
    if (duplicate != null) {
      if (!_canApplyRemote(duplicate.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: duplicate.syncStatus,
        );
        return;
      }
      await (_database.update(_database.readingLogs)
            ..where((row) => row.id.equals(duplicate.id)))
          .write(companion.copyWith(id: const Value.absent()));
      return;
    }

    await _database.into(_database.readingLogs).insert(companion);
  }

  Future<void> _applyReflectionLog(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findGunahLogByRemoteId(change.remoteId);
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.gunahLogs,
        )..where((row) => row.remoteId.equals(change.remoteId))).write(
          GunahLogsCompanion(
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    final trackerItemId = await _resolveReflectionTrackerItemId(
      change.payload,
      fallbackLocalId: existing?.trackerItemId,
    );
    final companion = const ReflectionSyncMapper()
        .payloadToCompanion(change.payload, trackerItemLocalId: trackerItemId)
        .copyWith(
          syncStatus: const Value(SyncRecordStatuses.synced),
          lastSyncedAt: Value(effectiveLastSyncedAt),
        );

    if (existing != null) {
      if (!_canApplyRemote(existing.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
        return;
      }
      await (_database.update(
        _database.gunahLogs,
      )..where((row) => row.remoteId.equals(change.remoteId))).write(companion);
      return;
    }

    final logDate = _dateValue(change.payload, 'local_date');
    final reflectionType = companion.reflectionType.present
        ? companion.reflectionType.value
        : 'daily_reflection';
    // Self-corrections can be several per item and day, so only the remote
    // id identifies them; a daily reflection is one per item, day and type.
    final duplicate = reflectionType == 'self_correction'
        ? null
        : await _findGunahLogByItemAndDate(
            trackerItemId: trackerItemId,
            logDate: logDate,
            reflectionType: reflectionType,
          );
    if (duplicate != null) {
      if (!_canApplyRemote(duplicate.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: duplicate.syncStatus,
        );
        return;
      }
      await (_database.update(
        _database.gunahLogs,
      )..where((row) => row.id.equals(duplicate.id))).write(companion);
      return;
    }

    await _database.into(_database.gunahLogs).insert(companion);
  }

  Future<void> _applyKazaTracker(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findKazaTrackerByRemoteId(change.remoteId);
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.kazaTrackers,
        )..where((row) => row.remoteId.equals(change.remoteId))).write(
          KazaTrackersCompanion(
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    final mapper = const KazaSyncMapper();
    final companion = mapper
        .trackerPayloadToCompanion(change.payload)
        .copyWith(
          syncStatus: const Value(SyncRecordStatuses.synced),
          lastSyncedAt: Value(effectiveLastSyncedAt),
        );

    if (existing != null) {
      if (!_canApplyRemote(existing.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
        return;
      }
      await (_database.update(_database.kazaTrackers)
            ..where((row) => row.remoteId.equals(change.remoteId)))
          .write(companion.copyWith(id: const Value.absent()));
      return;
    }

    final prayerName = _requiredString(change.payload, 'prayer_name');
    final duplicate = await _findKazaTrackerByPrayerName(prayerName);
    if (duplicate != null) {
      if (!_canApplyRemote(duplicate.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: duplicate.syncStatus,
        );
        return;
      }
      await (_database.update(_database.kazaTrackers)
            ..where((row) => row.id.equals(duplicate.id)))
          .write(companion.copyWith(id: const Value.absent()));
      return;
    }

    await _database.into(_database.kazaTrackers).insert(companion);
  }

  Future<void> _applyKazaLog(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findKazaLogByRemoteId(change.remoteId);
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.kazaLogs,
        )..where((row) => row.remoteId.equals(change.remoteId))).write(
          KazaLogsCompanion(
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    final mapper = const KazaSyncMapper();
    final companion = mapper
        .logPayloadToCompanion(change.payload)
        .copyWith(
          syncStatus: const Value(SyncRecordStatuses.synced),
          lastSyncedAt: Value(effectiveLastSyncedAt),
        );

    if (existing != null) {
      if (!_canApplyRemote(existing.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
        return;
      }
      await (_database.update(_database.kazaLogs)
            ..where((row) => row.remoteId.equals(change.remoteId)))
          .write(companion.copyWith(id: const Value.absent()));
      return;
    }

    final prayerName = _requiredString(change.payload, 'prayer_name');
    final logDate = _dateValue(change.payload, 'log_date');
    final duplicate = await _findKazaLogByPrayerNameAndDate(
      prayerName: prayerName,
      logDate: logDate,
    );
    if (duplicate != null) {
      if (!_canApplyRemote(duplicate.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: duplicate.syncStatus,
        );
        return;
      }
      await (_database.update(_database.kazaLogs)
            ..where((row) => row.id.equals(duplicate.id)))
          .write(companion.copyWith(id: const Value.absent()));
      return;
    }

    await _database.into(_database.kazaLogs).insert(companion);
  }

  Future<void> _applyReminderCategory(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findReminderCategoryByRemoteId(change.remoteId);
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.reminderCategories,
        )..where((row) => row.remoteId.equals(change.remoteId))).write(
          ReminderCategoriesCompanion(
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    final companion = const ReminderSyncMapper()
        .categoryPayloadToCompanion(change.payload)
        .copyWith(
          syncStatus: const Value(SyncRecordStatuses.synced),
          lastSyncedAt: Value(effectiveLastSyncedAt),
        );

    if (existing != null) {
      if (!_canApplyRemote(existing.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
        return;
      }
      await (_database.update(
        _database.reminderCategories,
      )..where((row) => row.remoteId.equals(change.remoteId))).write(companion);
      return;
    }

    await _database
        .into(_database.reminderCategories)
        .insert(
          ReminderCategoriesCompanion.insert(
            id: change.remoteId,
            name: _requiredString(change.payload, 'name'),
          ).copyWith(
            remoteId: Value(change.remoteId),
            userId: Value(_stringValue(change.payload, 'user_id')),
            iconKey: Value(_stringValue(change.payload, 'icon_key')),
            colorToken: Value(_stringValue(change.payload, 'color_token')),
            isDefault: Value(_boolValue(change.payload, 'is_default') ?? false),
            sortOrder: Value(_intValue(change.payload, 'sort_order') ?? 0),
            syncStatus: const Value(SyncRecordStatuses.synced),
            createdAt: Value(_dateValue(change.payload, 'created_at')),
            updatedAt: Value(_dateValue(change.payload, 'updated_at')),
            deletedAt: Value(change.deletedAt),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
            sourceDeviceId: Value(
              _stringValue(change.payload, 'source_device_id'),
            ),
          ),
        );
  }

  Future<void> _applyReminderRule(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final existing = await _findReminderRuleByRemoteId(change.remoteId);
    if (change.operation == SyncOperationType.delete) {
      if (existing != null && _canApplyRemote(existing.syncStatus)) {
        await (_database.update(
          _database.reminderRules,
        )..where((row) => row.id.equals(existing.id))).write(
          ReminderRulesCompanion(
            isEnabled: const Value(false),
            deletedAt: Value(_deletedAt(change)),
            syncStatus: const Value(SyncRecordStatuses.synced),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
          ),
        );
      } else if (existing != null) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
      }
      return;
    }

    final categoryLocalId = await _resolveReminderCategoryId(
      change.payload,
      fallbackLocalId: existing?.categoryId,
    );
    final companion = const ReminderSyncMapper()
        .rulePayloadToCompanion(
          change.payload,
          categoryLocalId: categoryLocalId,
        )
        .copyWith(
          syncStatus: const Value(SyncRecordStatuses.synced),
          lastSyncedAt: Value(effectiveLastSyncedAt),
        );

    if (existing != null) {
      if (!_canApplyRemote(existing.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: existing.syncStatus,
        );
        return;
      }
      await (_database.update(
        _database.reminderRules,
      )..where((row) => row.id.equals(existing.id))).write(companion);
      return;
    }

    await _database
        .into(_database.reminderRules)
        .insert(
          ReminderRulesCompanion.insert(
            id: change.remoteId,
            targetType: _requiredString(change.payload, 'target_type'),
            targetId: _requiredString(change.payload, 'target_id'),
            title: _requiredString(change.payload, 'title'),
          ).copyWith(
            remoteId: Value(change.remoteId),
            userId: Value(_stringValue(change.payload, 'user_id')),
            titleKey: Value(_stringValue(change.payload, 'title_key')),
            descriptionKey: Value(
              _stringValue(change.payload, 'description_key'),
            ),
            isCore: Value(_boolValue(change.payload, 'is_core') ?? false),
            canDisable: Value(
              _boolValue(change.payload, 'can_disable') ?? true,
            ),
            deliveryMode: Value(
              _stringValue(change.payload, 'delivery_mode') ?? 'gentle_beep',
            ),
            prayerName: Value(_stringValue(change.payload, 'prayer_name')),
            fixedTimeMinutes: Value(
              _intValue(change.payload, 'fixed_time_minutes'),
            ),
            offsetMinutes: Value(_intValue(change.payload, 'offset_minutes')),
            repeatDays: Value(_stringValue(change.payload, 'repeat_days')),
            snoozePolicy: Value(
              _stringValue(change.payload, 'snooze_policy') ?? 'disabled',
            ),
            vibrationEnabled: Value(
              _boolValue(change.payload, 'vibration_enabled') ?? true,
            ),
            soundKey: Value(_stringValue(change.payload, 'sound_key')),
            scheduleType: Value(
              _stringValue(change.payload, 'schedule_type') ?? 'fixed_time',
            ),
            hour: Value(_intValue(change.payload, 'hour')),
            minute: Value(_intValue(change.payload, 'minute')),
            daysOfWeek: Value(_stringValue(change.payload, 'days_of_week')),
            anchorPrayer: Value(_stringValue(change.payload, 'anchor_prayer')),
            anchorOffset: Value(_intValue(change.payload, 'anchor_offset')),
            tone: Value(_stringValue(change.payload, 'tone') ?? 'gentle'),
            isEnabled: Value(_boolValue(change.payload, 'is_enabled') ?? true),
            note: Value(_stringValue(change.payload, 'note')),
            categoryId: Value(categoryLocalId),
            syncStatus: const Value(SyncRecordStatuses.synced),
            createdAt: Value(_dateValue(change.payload, 'created_at')),
            updatedAt: Value(_dateValue(change.payload, 'updated_at')),
            deletedAt: Value(change.deletedAt),
            version: Value(change.version),
            lastSyncedAt: Value(effectiveLastSyncedAt),
            sourceDeviceId: Value(
              _stringValue(change.payload, 'source_device_id'),
            ),
          ),
        );
  }

  Future<PrayerLog?> _findPrayerLogByRemoteId(String remoteId) {
    return (_database.select(
      _database.prayerLogs,
    )..where((row) => row.remoteId.equals(remoteId))).getSingleOrNull();
  }

  Future<KazaTracker?> _findKazaTrackerByRemoteId(String remoteId) {
    return (_database.select(
      _database.kazaTrackers,
    )..where((row) => row.remoteId.equals(remoteId))).getSingleOrNull();
  }

  Future<KazaLog?> _findKazaLogByRemoteId(String remoteId) {
    return (_database.select(
      _database.kazaLogs,
    )..where((row) => row.remoteId.equals(remoteId))).getSingleOrNull();
  }

  Future<PrayerLog?> _findPrayerLogByDateAndName({
    required DateTime prayerDate,
    required String prayerName,
  }) {
    return (_database.select(_database.prayerLogs)..where(
          (row) =>
              row.prayerDate.equalsValue(prayerDate) &
              row.prayerName.equals(prayerName),
        ))
        .getSingleOrNull();
  }

  Future<KazaTracker?> _findKazaTrackerByPrayerName(String prayerName) {
    return (_database.select(
      _database.kazaTrackers,
    )..where((row) => row.prayerName.equals(prayerName))).getSingleOrNull();
  }

  Future<KazaLog?> _findKazaLogByPrayerNameAndDate({
    required String prayerName,
    required DateTime logDate,
  }) {
    return (_database.select(_database.kazaLogs)..where(
          (row) =>
              row.prayerName.equals(prayerName) &
              row.logDate.equalsValue(logDate),
        ))
        .getSingleOrNull();
  }

  Future<ReminderCategory?> _findReminderCategoryByRemoteId(String remoteId) {
    return (_database.select(
      _database.reminderCategories,
    )..where((row) => row.remoteId.equals(remoteId))).getSingleOrNull();
  }

  Future<List<ReminderRule>> _findReminderRulesByRemoteId(String remoteId) {
    return (_database.select(
      _database.reminderRules,
    )..where((row) => row.remoteId.equals(remoteId))).get();
  }

  Future<ReminderRule?> _findReminderRuleByRemoteId(String remoteId) async {
    final rules = await _findReminderRulesByRemoteId(remoteId);
    if (rules.isEmpty) return null;
    if (rules.length == 1) return rules.first;

    // Selection policy:
    // - Prefer an active/non-deleted row if one exists.
    // - If multiple active rows exist, prefer the most recently updated row.
    // - Otherwise prefer the most recently updated soft-deleted row.
    final sorted = List<ReminderRule>.from(rules)
      ..sort((a, b) {
        final aDeleted = a.deletedAt != null;
        final bDeleted = b.deletedAt != null;
        if (aDeleted != bDeleted) {
          return aDeleted ? 1 : -1;
        }
        final cmpUpdated = b.updatedAt.compareTo(a.updatedAt);
        if (cmpUpdated != 0) return cmpUpdated;
        return a.id.compareTo(b.id);
      });

    final canonical = sorted.first;

    // Collapse extra duplicates.
    for (final extra in sorted.skip(1)) {
      final tombstoneId = 'tombstone_${extra.remoteId}_${extra.id}';
      await (_database.update(
        _database.reminderRules,
      )..where((row) => row.id.equals(extra.id))).write(
        ReminderRulesCompanion(
          remoteId: Value(tombstoneId),
          deletedAt: extra.deletedAt != null
              ? Value(extra.deletedAt)
              : Value(DateTime.now().toUtc()),
          isEnabled: const Value(false),
          syncStatus: const Value(SyncRecordStatuses.synced),
        ),
      );
    }

    return canonical;
  }

  Future<DailyAmalLog?> _findDailyAmalLogByRemoteId(String remoteId) {
    return (_database.select(
      _database.dailyAmalLogs,
    )..where((row) => row.remoteId.equals(remoteId))).getSingleOrNull();
  }

  Future<DhikrLog?> _findDhikrLogByRemoteId(String remoteId) {
    return (_database.select(
      _database.dhikrLogs,
    )..where((row) => row.remoteId.equals(remoteId))).getSingleOrNull();
  }

  Future<ReadingLog?> _findReadingLogByRemoteId(String remoteId) {
    return (_database.select(
      _database.readingLogs,
    )..where((row) => row.remoteId.equals(remoteId))).getSingleOrNull();
  }

  Future<GunahLog?> _findGunahLogByRemoteId(String remoteId) {
    return (_database.select(
      _database.gunahLogs,
    )..where((row) => row.remoteId.equals(remoteId))).getSingleOrNull();
  }

  Future<DailyAmalLog?> _findDailyAmalLogByItemAndDate({
    required String trackerItemId,
    required DateTime logDate,
  }) {
    return (_database.select(_database.dailyAmalLogs)..where(
          (row) =>
              row.trackerItemId.equals(trackerItemId) &
              row.logDate.equalsValue(logDate),
        ))
        .getSingleOrNull();
  }

  Future<DhikrLog?> _findDhikrLogByItemAndDate({
    required String trackerItemId,
    required DateTime logDate,
  }) {
    return (_database.select(_database.dhikrLogs)..where(
          (row) =>
              row.trackerItemId.equals(trackerItemId) &
              row.logDate.equalsValue(logDate),
        ))
        .getSingleOrNull();
  }

  Future<ReadingLog?> _findReadingLogByItemAndDate({
    required String trackerItemId,
    required DateTime logDate,
  }) {
    return (_database.select(_database.readingLogs)..where(
          (row) =>
              row.trackerItemId.equals(trackerItemId) &
              row.logDate.equalsValue(logDate),
        ))
        .getSingleOrNull();
  }

  Future<GunahLog?> _findGunahLogByItemAndDate({
    required String trackerItemId,
    required DateTime logDate,
    required String reflectionType,
  }) {
    return (_database.select(_database.gunahLogs)
          ..where(
            (row) =>
                row.trackerItemId.equals(trackerItemId) &
                row.logDate.equalsValue(logDate) &
                row.reflectionType.equals(reflectionType),
          )
          ..limit(1))
        .getSingleOrNull();
  }

  Future<AppSetting?> _findAppSettingByRemoteId(String remoteId) {
    return (_database.select(
      _database.appSettings,
    )..where((row) => row.remoteId.equals(remoteId))).getSingleOrNull();
  }

  Future<AppSetting?> _findAppSettingByKey(String key) {
    return (_database.select(
      _database.appSettings,
    )..where((row) => row.key.equals(key))).getSingleOrNull();
  }

  Future<TrackerCategory?> _findTrackerCategoryByRemoteId(String remoteId) {
    return (_database.select(
      _database.trackerCategories,
    )..where((row) => row.remoteId.equals(remoteId))).getSingleOrNull();
  }

  Future<TrackerItem?> _findTrackerItemByRemoteId(String remoteId) {
    return (_database.select(
      _database.trackerItems,
    )..where((row) => row.remoteId.equals(remoteId))).getSingleOrNull();
  }

  Future<String> _resolveCategoryId(
    Map<String, dynamic> payload, {
    String? fallbackLocalId,
  }) async {
    final categoryRemoteId =
        _stringValue(payload, 'category_remote_id') ??
        _stringValue(payload, 'category_id');
    if (categoryRemoteId != null) {
      final category = await _findTrackerCategoryByRemoteId(categoryRemoteId);
      if (category != null) return category.id;
    }

    final categoryLocalId = _stringValue(payload, 'category_local_id');
    if (categoryLocalId != null) {
      final category = await (_database.select(
        _database.trackerCategories,
      )..where((row) => row.id.equals(categoryLocalId))).getSingleOrNull();
      if (category != null) return category.id;
    }

    if (fallbackLocalId != null) return fallbackLocalId;

    throw SyncMissingParentException(
      'Remote tracker item references a category that is not in local Drift.',
      payload,
    );
  }

  Future<String> _resolveReflectionTrackerItemId(
    Map<String, dynamic> payload, {
    String? fallbackLocalId,
  }) async {
    final mapper = const ReflectionSyncMapper();
    final trackerItemRemoteId = mapper.trackerItemRemoteIdFromPayload(payload);
    if (trackerItemRemoteId != null) {
      final item = await _findTrackerItemByRemoteId(trackerItemRemoteId);
      if (item != null) return item.id;
    }

    final trackerItemLocalId = mapper.trackerItemLocalIdFromPayload(payload);
    if (trackerItemLocalId != null) {
      final item = await (_database.select(
        _database.trackerItems,
      )..where((row) => row.id.equals(trackerItemLocalId))).getSingleOrNull();
      if (item != null) return item.id;
    }

    if (fallbackLocalId != null) return fallbackLocalId;

    throw SyncMissingParentException(
      'Remote reflection log references a tracker item that is not in local Drift.',
      payload,
    );
  }

  Future<String> _resolveTrackerItemId(
    Map<String, dynamic> payload, {
    String? fallbackLocalId,
  }) async {
    final trackerItemRemoteId =
        _stringValue(payload, 'dhikr_item_remote_id') ??
        _stringValue(payload, 'dhikr_item_id') ??
        _stringValue(payload, 'tracker_item_remote_id') ??
        _stringValue(payload, 'tracker_item_id');
    if (trackerItemRemoteId != null) {
      final trackerItem = await _findTrackerItemByRemoteId(trackerItemRemoteId);
      if (trackerItem != null) return trackerItem.id;
    }

    if (fallbackLocalId != null) return fallbackLocalId;

    throw SyncMissingParentException(
      'Remote tracker log references a tracker item that is not in local Drift. Missing remote ID: $trackerItemRemoteId',
      payload,
    );
  }

  Future<String?> _resolveReminderCategoryId(
    Map<String, dynamic> payload, {
    String? fallbackLocalId,
  }) async {
    final categoryRemoteId =
        _stringValue(payload, 'category_remote_id') ??
        _stringValue(payload, 'reminder_category_remote_id') ??
        _stringValue(payload, 'category_id');
    if (categoryRemoteId != null) {
      final category = await _findReminderCategoryByRemoteId(categoryRemoteId);
      if (category != null) return category.id;
      throw SyncMissingParentException(
        'Remote reminder rule references a category that is not in local Drift.',
        payload,
      );
    }

    final categoryLocalId = _stringValue(payload, 'category_local_id');
    if (categoryLocalId != null) {
      final category = await (_database.select(
        _database.reminderCategories,
      )..where((row) => row.id.equals(categoryLocalId))).getSingleOrNull();
      if (category != null) return category.id;
    }

    return fallbackLocalId;
  }

  /// A pulled change may replace a local row that has nothing to push: a
  /// synced row, or a local_only row. For a signed-in user local_only rows
  /// are only device-made placeholders (today's prayer rows, kaza trackers,
  /// auto-missed marks); guest data is adopted as pending before any pull.
  /// Keeping them blocked hid the other phone's prayers and kaza for good.
  /// Day planner rows. Unlike the placeholder rows of other tables, a
  /// `local_only` planner row is the user's own data (made as a guest or
  /// before the planner synced), so only synced rows are overwritten; any
  /// other local row is kept and pushed, and wins or conflicts there.
  Future<void> _applyPlannerRow(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final writer = PlannerRemoteWriter(_database);
    final localStatus = await writer.localSyncStatus(
      change.tableName,
      change.remoteId,
      change.payload,
    );
    if (localStatus != null && localStatus != SyncRecordStatuses.synced) {
      await _recordProtectedRemoteChange(change, localSyncStatus: localStatus);
      return;
    }
    if (change.operation == SyncOperationType.delete) {
      if (localStatus == null) return;
      await writer.markDeleted(
        change.tableName,
        change.remoteId,
        deletedAt: _deletedAt(change),
        version: change.version,
        lastSyncedAt: effectiveLastSyncedAt,
      );
      return;
    }
    await writer.write(
      change.tableName,
      change.payload,
      remoteId: change.remoteId,
      version: change.version,
      lastSyncedAt: effectiveLastSyncedAt,
    );
  }

  /// Goal rows (planner phase 2b): like the planner, a `local_only` row is
  /// the user's own data, so only synced rows are overwritten.
  Future<void> _applyGoalRow(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );
    final writer = GoalsRemoteWriter(_database);
    final localStatus = await writer.localSyncStatus(
      change.tableName,
      change.remoteId,
      payload: change.payload,
    );
    if (localStatus != null && localStatus != SyncRecordStatuses.synced) {
      await _recordProtectedRemoteChange(change, localSyncStatus: localStatus);
      return;
    }
    if (change.operation == SyncOperationType.delete) {
      if (localStatus == null) return;
      await writer.markDeleted(
        change.tableName,
        change.remoteId,
        deletedAt: _deletedAt(change),
        version: change.version,
        lastSyncedAt: effectiveLastSyncedAt,
      );
      return;
    }
    await writer.write(
      change.tableName,
      change.payload,
      remoteId: change.remoteId,
      version: change.version,
      lastSyncedAt: effectiveLastSyncedAt,
    );
  }

  bool _canApplyRemote(String syncStatus) {
    return syncStatus == SyncRecordStatuses.synced ||
        syncStatus == SyncRecordStatuses.localOnly;
  }

  Future<void> _recordProtectedRemoteChange(
    SyncPullChange change, {
    required String localSyncStatus,
  }) {
    final diagnostic = jsonEncode({
      'table': change.tableName,
      'remoteId': change.remoteId,
      'operation': change.operation.wireName,
      'serverVersion': change.serverVersion,
      'version': change.version,
      'localSyncStatus': localSyncStatus,
      'reason': 'local_row_not_synced',
    });

    return _database
        .into(_database.syncMetadata)
        .insertOnConflictUpdate(
          SyncMetadataCompanion.insert(
            key: protectedRemoteChangeMetadataKey,
            value: Value(diagnostic),
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
  }

  DateTime _deletedAt(SyncPullChange change) {
    return change.deletedAt ?? _dateValue(change.payload, 'deleted_at');
  }

  DateTime _lastSyncedAt(
    Map<String, dynamic> payload, {
    required DateTime fallback,
  }) {
    final value = payload['last_synced_at'] ?? payload['lastSyncedAt'];
    if (value == null) return fallback;
    if (value is DateTime) return value.toUtc();
    if (value is String && value.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed.toUtc();
    }
    throw FormatException(
      'Remote payload field "last_synced_at" must be an ISO timestamp.',
      payload,
    );
  }

  String _requiredString(Map<String, dynamic> payload, String key) {
    final value = _stringValue(payload, key);
    if (value == null) {
      throw FormatException('Remote payload requires "$key".', payload);
    }
    return value;
  }

  String? _stringValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return value.toString();
  }

  int? _intValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  double? _doubleValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  bool? _boolValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value == null) return null;
    if (value is bool) return value;
    if (value is String) {
      return switch (value.toLowerCase()) {
        'true' => true,
        'false' => false,
        _ => null,
      };
    }
    return null;
  }

  DateTime _dateValue(Map<String, dynamic> payload, String key) {
    final value = payload[key];
    if (value is DateTime) return value.toUtc();
    if (value is String) {
      final dateValueStr = value.length == 10
          ? '${value}T00:00:00.000Z'
          : value;
      final parsed = DateTime.tryParse(dateValueStr);
      if (parsed != null) return parsed.toUtc();
    }
    throw FormatException(
      'Remote payload requires ISO timestamp "$key".',
      payload,
    );
  }

  Future<void> _applyDuaUserState(
    SyncPullChange change, {
    required DateTime lastSyncedAt,
  }) async {
    final effectiveLastSyncedAt = _lastSyncedAt(
      change.payload,
      fallback: lastSyncedAt,
    );

    if (change.operation == SyncOperationType.delete) {
      final remoteId =
          change.payload['remote_id'] as String? ?? change.remoteId;
      final localRow =
          await (_database.select(_database.duaUserStates)
                ..where((tbl) => tbl.remoteId.equals(remoteId))
                ..limit(1))
              .getSingleOrNull();
      if (localRow == null) return;
      // An unsent local change (e.g. a new favourite) is kept, like other
      // tables do; it is pushed and wins or conflicts there.
      if (!_canApplyRemote(localRow.syncStatus)) {
        await _recordProtectedRemoteChange(
          change,
          localSyncStatus: localRow.syncStatus,
        );
        return;
      }
      await (_database.delete(
        _database.duaUserStates,
      )..where((tbl) => tbl.id.equals(localRow.id))).go();
      return;
    }

    final duaId = change.payload['dua_id'] as String?;
    if (duaId == null) {
      return;
    }

    final localRow =
        await (_database.select(_database.duaUserStates)
              ..where((tbl) => tbl.duaId.equals(duaId))
              ..limit(1))
            .getSingleOrNull();
    if (localRow != null && !_canApplyRemote(localRow.syncStatus)) {
      await _recordProtectedRemoteChange(
        change,
        localSyncStatus: localRow.syncStatus,
      );
      return;
    }

    final companion = duaUserStateMapper
        .payloadToCompanion(change.payload)
        .copyWith(
          id: Value(localRow?.id ?? const Uuid().v4()),
          lastSyncedAt: Value(effectiveLastSyncedAt),
        );

    await _database
        .into(_database.duaUserStates)
        .insertOnConflictUpdate(companion);
  }
}

final class _DeferredChange {
  const _DeferredChange(this.change, this.deferredAt);

  final SyncPullChange change;
  final DateTime deferredAt;
}
