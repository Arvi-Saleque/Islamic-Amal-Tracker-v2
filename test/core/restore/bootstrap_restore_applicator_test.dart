import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/restore/domain/bootstrap_restore_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/bootstrap_restore_applicator.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';

void main() {
  group('BootstrapRestoreApplicator', () {
    late AppDatabase database;
    late SyncMetadataDao metadataDao;
    late BootstrapRestoreApplicator applicator;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      metadataDao = SyncMetadataDao(database);
      applicator = BootstrapRestoreApplicator(
        database: database,
        metadataDao: metadataDao,
        remoteApplier: Phase7SyncRemoteApplier(database),
        clock: () => _restoredAt,
      );
    });

    tearDown(() async {
      await database.close();
    });

    test(
      'inserts app_settings, tracker_categories, and tracker_items',
      () async {
        await applicator.applyBootstrapRestore(
          response: _response(),
          userId: _userId,
          deviceId: _deviceId,
          clearLocalDatabase: true,
        );

        final settings = await database.select(database.appSettings).get();
        final categories = await database
            .select(database.trackerCategories)
            .get();
        final items = await database.select(database.trackerItems).get();

        expect(settings, hasLength(1));
        expect(settings.single.remoteId, _settingRemoteId);
        expect(settings.single.userId, _userId);
        expect(settings.single.syncStatus, SyncRecordStatuses.synced);
        expect(settings.single.version, 3);
        expect(settings.single.lastSyncedAt?.toUtc(), _restoredAt);

        expect(categories, hasLength(1));
        expect(categories.single.id, _categoryRemoteId);
        expect(categories.single.remoteId, _categoryRemoteId);
        expect(categories.single.userId, _userId);

        expect(items, hasLength(1));
        expect(items.single.id, _itemRemoteId);
        expect(items.single.remoteId, _itemRemoteId);
        expect(items.single.categoryId, _categoryRemoteId);
        expect(items.single.userId, _userId);
      },
    );

    test('updates existing synced row by remoteId', () async {
      await _insertExistingSetting(database, value: 'old');

      await applicator.applyBootstrapRestore(
        response: _response(
          appSettings: [_settingRow(value: 'new', version: 9)],
          trackerCategories: const [],
          trackerItems: const [],
          dailyAmalLogs: const [],
        ),
        userId: _userId,
        deviceId: _deviceId,
        clearLocalDatabase: false,
      );

      final settings = await database.select(database.appSettings).get();
      expect(settings, hasLength(1));
      expect(settings.single.value, 'new');
      expect(settings.single.version, 9);
      expect(settings.single.syncStatus, SyncRecordStatuses.synced);
    });

    test('restores category before dependent item', () async {
      await applicator.applyBootstrapRestore(
        response: _response(
          appSettings: const [],
          trackerCategories: [_categoryRow(name: 'Dependency category')],
          trackerItems: [_itemRow(title: 'Dependency item')],
          dailyAmalLogs: [_dailyAmalLogRow()],
        ),
        userId: _userId,
        deviceId: _deviceId,
        clearLocalDatabase: true,
      );

      final category = await _categoryByRemoteId(database, _categoryRemoteId);
      final item = await _itemByRemoteId(database, _itemRemoteId);
      final dailyLog = await database
          .select(database.dailyAmalLogs)
          .getSingle();
      expect(category.name, 'Dependency category');
      expect(item.categoryId, category.id);
      expect(dailyLog.trackerItemId, item.id);
      expect(dailyLog.isCompleted, isTrue);
    });

    test('restores dhikr item before dependent dhikr log', () async {
      await applicator.applyBootstrapRestore(
        response: _response(
          appSettings: const [],
          trackerCategories: [
            _categoryRow(section: TrackerSection.dhikr.value),
          ],
          trackerItems: const [],
          dailyAmalLogs: const [],
          dhikrItems: [
            _itemRow(
              remoteId: _dhikrItemRemoteId,
              section: TrackerSection.dhikr.value,
              title: 'Restored dhikr',
              trackerType: TrackerType.counter.value,
            ),
          ],
          dhikrLogs: [_dhikrLogRow()],
        ),
        userId: _userId,
        deviceId: _deviceId,
        clearLocalDatabase: true,
      );

      final item = await _itemByRemoteId(database, _dhikrItemRemoteId);
      final log = await database.select(database.dhikrLogs).getSingle();
      expect(item.section, TrackerSection.dhikr.value);
      expect(log.trackerItemId, item.id);
      expect(log.completedCount, 33);
    });

    test('restores reminder category before dependent reminder rule', () async {
      await applicator.applyBootstrapRestore(
        response: _response(
          appSettings: const [],
          trackerCategories: const [],
          trackerItems: const [],
          dailyAmalLogs: const [],
          reminderCategories: [_reminderCategoryRow()],
          reminderRules: [_reminderRuleRow()],
        ),
        userId: _userId,
        deviceId: _deviceId,
        clearLocalDatabase: true,
      );

      final category = await _reminderCategoryByRemoteId(
        database,
        _reminderCategoryRemoteId,
      );
      final rule = await database.select(database.reminderRules).getSingle();
      expect(category.remoteId, _reminderCategoryRemoteId);
      expect(rule.remoteId, _reminderRuleRemoteId);
      expect(rule.categoryId, category.id);
      expect(rule.isEnabled, isTrue);
      expect(rule.syncStatus, SyncRecordStatuses.synced);
    });

    test('restores disabled reminder rule without enabling it', () async {
      await applicator.applyBootstrapRestore(
        response: _response(
          appSettings: const [],
          trackerCategories: const [],
          trackerItems: const [],
          dailyAmalLogs: const [],
          reminderCategories: [_reminderCategoryRow()],
          reminderRules: [_reminderRuleRow(isEnabled: false)],
        ),
        userId: _userId,
        deviceId: _deviceId,
        clearLocalDatabase: true,
      );

      final rule = await database.select(database.reminderRules).getSingle();
      expect(rule.isEnabled, isFalse);
      expect(rule.deletedAt, isNull);
    });

    test(
      'item links to existing local category resolved by remoteId',
      () async {
        await _insertExistingCategory(database);

        await applicator.applyBootstrapRestore(
          response: _response(
            appSettings: const [],
            trackerCategories: [_categoryRow(name: 'Updated category')],
            trackerItems: [_itemRow(title: 'Remote linked item')],
            dailyAmalLogs: [_dailyAmalLogRow()],
          ),
          userId: _userId,
          deviceId: _deviceId,
          clearLocalDatabase: false,
        );

        final category = await _categoryByRemoteId(database, _categoryRemoteId);
        final item = await _itemByRemoteId(database, _itemRemoteId);
        final dailyLog = await database
            .select(database.dailyAmalLogs)
            .getSingle();
        expect(category.id, 'local-category-id');
        expect(category.name, 'Updated category');
        expect(item.categoryId, 'local-category-id');
        expect(dailyLog.trackerItemId, item.id);
      },
    );

    test('does not duplicate rows when applied repeatedly', () async {
      await applicator.applyBootstrapRestore(
        response: _response(),
        userId: _userId,
        deviceId: _deviceId,
        clearLocalDatabase: true,
      );
      await applicator.applyBootstrapRestore(
        response: _response(),
        userId: _userId,
        deviceId: _deviceId,
        clearLocalDatabase: false,
      );

      expect(await database.select(database.appSettings).get(), hasLength(1));
      expect(
        await database.select(database.trackerCategories).get(),
        hasLength(1),
      );
      expect(await database.select(database.trackerItems).get(), hasLength(1));
      expect(await database.select(database.dailyAmalLogs).get(), hasLength(1));
      expect(
        await database.select(database.reminderCategories).get(),
        hasLength(1),
      );
      expect(await database.select(database.reminderRules).get(), hasLength(1));
    });

    test('missing category causes rollback without orphan items', () async {
      final missingCategoryId = '30000000-0000-4000-8000-000000000099';

      await expectLater(
        applicator.applyBootstrapRestore(
          response: _response(
            appSettings: [_settingRow(key: 'rollback.setting')],
            trackerCategories: const [],
            trackerItems: [_itemRow(categoryRemoteId: missingCategoryId)],
            dailyAmalLogs: [_dailyAmalLogRow()],
          ),
          userId: _userId,
          deviceId: _deviceId,
          clearLocalDatabase: true,
        ),
        throwsA(
          isA<BootstrapRestoreApplyException>().having(
            (error) => error.message,
            'message',
            contains('Restore failed while applying table: tracker_items'),
          ),
        ),
      );

      expect(await database.select(database.appSettings).get(), isEmpty);
      expect(await database.select(database.trackerCategories).get(), isEmpty);
      expect(await database.select(database.trackerItems).get(), isEmpty);
      expect(await database.select(database.dailyAmalLogs).get(), isEmpty);
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastPullCursor),
        isNull,
      );
    });

    test('does not enqueue outbox operations', () async {
      await applicator.applyBootstrapRestore(
        response: _response(),
        userId: _userId,
        deviceId: _deviceId,
        clearLocalDatabase: true,
      );

      expect(await SyncOutboxDao(database).getPendingOperations(), isEmpty);
      expect(await database.select(database.syncOutbox).get(), isEmpty);
    });

    test('saves last_pull_cursor metadata', () async {
      await applicator.finalizeBootstrapRestore(
        userId: _userId,
        deviceId: _deviceId,
        snapshotCursor: '77',
        appSettingsCount: 0,
        trackerCategoriesCount: 0,
        trackerItemsCount: 0,
        dailyAmalLogsCount: 0,
        dhikrItemsCount: 0,
        dhikrLogsCount: 0,
        readingItemsCount: 0,
        readingLogsCount: 0,
        reflectionLogsCount: 0,
        duaUserStatesCount: 0,
        prayerLogsCount: 0,
        kazaTrackersCount: 0,
        kazaLogsCount: 0,
        reminderCategoriesCount: 0,
        reminderRulesCount: 0,
      );

      expect(await metadataDao.getValue(SyncMetadataKeys.lastPullCursor), '77');
    });

    test('saves last_full_restore_at metadata', () async {
      await applicator.finalizeBootstrapRestore(
        userId: _userId,
        deviceId: _deviceId,
        snapshotCursor: '42',
        appSettingsCount: 1,
        trackerCategoriesCount: 1,
        trackerItemsCount: 1,
        dailyAmalLogsCount: 1,
        dhikrItemsCount: 1,
        dhikrLogsCount: 1,
        readingItemsCount: 1,
        readingLogsCount: 1,
        reflectionLogsCount: 1,
        duaUserStatesCount: 1,
        prayerLogsCount: 1,
        kazaTrackersCount: 1,
        kazaLogsCount: 1,
        reminderCategoriesCount: 1,
        reminderRulesCount: 1,
      );

      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastFullRestoreAt),
        _restoredAt.toIso8601String(),
      );
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastSyncSuccessAt),
        _restoredAt.toIso8601String(),
      );
      expect(
        await metadataDao.getValue(SyncMetadataKeys.currentUserId),
        _userId,
      );
      expect(await metadataDao.getValue('attached_cloud_user_id'), _userId);
      expect(await metadataDao.getValue(SyncMetadataKeys.deviceId), _deviceId);
      expect(
        await metadataDao.getValue(
          SyncMetadataKeys.lastBootstrapAppSettingsCount,
        ),
        '1',
      );
      expect(
        await metadataDao.getValue(
          SyncMetadataKeys.lastBootstrapTrackerCategoriesCount,
        ),
        '1',
      );
      expect(
        await metadataDao.getValue(
          SyncMetadataKeys.lastBootstrapTrackerItemsCount,
        ),
        '1',
      );
      expect(
        await metadataDao.getValue('last_bootstrap_daily_amal_logs_count'),
        '1',
      );
      expect(
        await metadataDao.getValue('last_bootstrap_reminder_categories_count'),
        '1',
      );
      expect(
        await metadataDao.getValue('last_bootstrap_reminder_rules_count'),
        '1',
      );
    });

    test('preserves deletedAt from server', () async {
      final deletedAt = DateTime.utc(2026, 6, 1, 6);

      await applicator.applyBootstrapRestore(
        response: _response(
          trackerCategories: [_categoryRow(deletedAt: deletedAt)],
          trackerItems: [_itemRow(deletedAt: deletedAt)],
        ),
        userId: _userId,
        deviceId: _deviceId,
        clearLocalDatabase: true,
      );

      final category = await _categoryByRemoteId(database, _categoryRemoteId);
      final item = await _itemByRemoteId(database, _itemRemoteId);
      expect(category.deletedAt?.toUtc(), deletedAt);
      expect(category.isArchived, isTrue);
      expect(item.deletedAt?.toUtc(), deletedAt);
      expect(item.isArchived, isTrue);
    });

    test('does not overwrite a local pending row', () async {
      await _insertExistingCategory(database);
      await _insertExistingItem(
        database,
        title: 'Local pending title',
        syncStatus: SyncRecordStatuses.pending,
      );

      await applicator.applyBootstrapRestore(
        response: _response(
          trackerCategories: [_categoryRow()],
          trackerItems: [_itemRow(title: 'Remote title')],
          appSettings: const [],
        ),
        userId: _userId,
        deviceId: _deviceId,
        clearLocalDatabase: false,
      );

      final item = await _itemByRemoteId(database, _itemRemoteId);
      expect(item.title, 'Local pending title');
      expect(item.syncStatus, SyncRecordStatuses.pending);
    });

    test(
      'rolls back transaction when one table payload is malformed',
      () async {
        await _insertExistingSetting(
          database,
          remoteId: 'legacy-setting-remote-id',
          key: 'legacy.setting',
          value: 'legacy',
        );

        await expectLater(
          applicator.applyBootstrapRestore(
            response: _response(
              trackerItems: [
                _itemRow()
                  ..remove('category_remote_id')
                  ..remove('category_id'),
              ],
              dailyAmalLogs: [_dailyAmalLogRow()],
            ),
            userId: _userId,
            deviceId: _deviceId,
            clearLocalDatabase: true,
          ),
          throwsA(isA<BootstrapRestoreApplyException>()),
        );

        final settings = await database.select(database.appSettings).get();
        expect(settings, hasLength(1));
        expect(settings.single.key, 'legacy.setting');
        expect(
          await (database.select(
            database.trackerCategories,
          )..where((row) => row.remoteId.equals(_categoryRemoteId))).get(),
          isEmpty,
        );
        expect(
          await metadataDao.getValue(SyncMetadataKeys.lastPullCursor),
          isNull,
        );
      },
    );

    test(
      'clearLocalDatabase=false does not clear existing local data',
      () async {
        await _insertExtraCategory(database);

        await applicator.applyBootstrapRestore(
          response: _response(),
          userId: _userId,
          deviceId: _deviceId,
          clearLocalDatabase: false,
        );

        final categories = await database
            .select(database.trackerCategories)
            .get();
        expect(
          categories.map((category) => category.remoteId),
          contains('extra'),
        );
        expect(
          categories.map((category) => category.remoteId),
          contains(_categoryRemoteId),
        );
      },
    );

    test(
      'clearLocalDatabase=true preserves user-created rows that appeared before apply',
      () async {
        await _insertExtraCategory(database);

        await applicator.applyBootstrapRestore(
          response: _response(),
          userId: _userId,
          deviceId: _deviceId,
          clearLocalDatabase: true,
        );

        final categories = await database
            .select(database.trackerCategories)
            .get();
        expect(
          categories.map((category) => category.remoteId),
          contains('extra'),
        );
        expect(
          categories.map((category) => category.remoteId),
          contains(_categoryRemoteId),
        );
      },
    );

    test(
      'malformed prayer_logs restore data throws BootstrapRestoreApplyException with details',
      () async {
        await expectLater(
          applicator.applyBootstrapRestore(
            response: _response(
              prayerLogs: [_prayerLogRow()..remove('prayer_key')],
            ),
            userId: _userId,
            deviceId: _deviceId,
            clearLocalDatabase: true,
          ),
          throwsA(
            isA<BootstrapRestoreApplyException>()
                .having(
                  (error) => error.message,
                  'message',
                  contains('Restore failed while applying table: prayer_logs'),
                )
                .having((error) => error.tableName, 'tableName', 'prayer_logs')
                .having(
                  (error) => error.originalExceptionType,
                  'originalExceptionType',
                  isNotNull,
                )
                .having(
                  (error) => error.originalExceptionMessage,
                  'originalExceptionMessage',
                  contains('prayer_key'),
                ),
          ),
        );
      },
    );

    test(
      'valid prayer_logs payload maps into local Drift successfully',
      () async {
        await applicator.applyBootstrapRestore(
          response: _response(
            prayerLogs: [
              _prayerLogRow(
                remoteId: '30000000-0000-4000-8000-000000000098',
                prayerKey: 'fajr',
              ),
            ],
          ),
          userId: _userId,
          deviceId: _deviceId,
          clearLocalDatabase: true,
        );

        final logs = await database.select(database.prayerLogs).get();
        expect(logs, hasLength(1));
        expect(logs.single.remoteId, '30000000-0000-4000-8000-000000000098');
        expect(logs.single.prayerName, 'fajr');
        expect(logs.single.fardStatus, 'prayed');
        expect(logs.single.version, 2);
      },
    );

    test(
      'duplicate same user/localDate/prayerKey does not crash restore; it upserts/updates correctly',
      () async {
        await database
            .into(database.prayerLogs)
            .insert(
              PrayerLogsCompanion.insert(
                id: '30000000-0000-4000-8000-000000000088',
                remoteId: const Value('30000000-0000-4000-8000-000000000088'),
                userId: const Value(_userId),
                prayerDate: DateTime.utc(2026, 6, 3),
                prayerName: 'fajr',
                fardRakat: 2,
                fardStatus: const Value('not_marked'),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(_createdAt),
                updatedAt: Value(_updatedAt),
              ),
            );

        await applicator.applyBootstrapRestore(
          response: _response(
            prayerLogs: [
              _prayerLogRow(
                remoteId: '30000000-0000-4000-8000-000000000089',
                prayerKey: 'fajr',
                fardStatus: 'prayed',
              ),
            ],
          ),
          userId: _userId,
          deviceId: _deviceId,
          clearLocalDatabase: false,
        );

        final logs = await database.select(database.prayerLogs).get();
        expect(logs, hasLength(1));
        expect(logs.single.id, '30000000-0000-4000-8000-000000000088');
        expect(logs.single.remoteId, '30000000-0000-4000-8000-000000000089');
        expect(logs.single.fardStatus, 'prayed');
      },
    );

    test('restore after previous partial failed attempt works', () async {
      await _insertExistingSetting(database, value: 'old-theme');

      await applicator.applyBootstrapRestore(
        response: _response(
          appSettings: [_settingRow(value: 'new-theme')],
          prayerLogs: [_prayerLogRow()],
        ),
        userId: _userId,
        deviceId: _deviceId,
        clearLocalDatabase: false,
      );

      final settings = await database.select(database.appSettings).get();
      expect(settings, hasLength(1));
      expect(settings.single.value, 'new-theme');

      final prayerLogs = await database.select(database.prayerLogs).get();
      expect(prayerLogs, hasLength(1));
    });
  });
}

const _userId = '123e4567-e89b-42d3-a456-426614174099';
const _deviceId = '123e4567-e89b-42d3-a456-426614174001';
const _settingRemoteId = '30000000-0000-4000-8000-000000000010';
const _categoryRemoteId = '30000000-0000-4000-8000-000000000011';
const _itemRemoteId = '30000000-0000-4000-8000-000000000012';
const _dailyLogRemoteId = '30000000-0000-4000-8000-000000000013';
const _dhikrItemRemoteId = '30000000-0000-4000-8000-000000000014';
const _dhikrLogRemoteId = '30000000-0000-4000-8000-000000000015';
const _reminderCategoryRemoteId = '30000000-0000-4000-8000-000000000016';
const _reminderRuleRemoteId = '30000000-0000-4000-8000-000000000017';
final _createdAt = DateTime.utc(2026, 5, 30, 8);
final _updatedAt = DateTime.utc(2026, 6, 1, 9);
final _restoredAt = DateTime.utc(2026, 6, 2, 10);

BootstrapRestoreResponse _response({
  String serverCursor = '42',
  List<Map<String, dynamic>>? appSettings,
  List<Map<String, dynamic>>? trackerCategories,
  List<Map<String, dynamic>>? trackerItems,
  List<Map<String, dynamic>>? dailyAmalLogs,
  List<Map<String, dynamic>>? dhikrItems,
  List<Map<String, dynamic>>? dhikrLogs,
  List<Map<String, dynamic>>? reminderCategories,
  List<Map<String, dynamic>>? reminderRules,
  List<Map<String, dynamic>>? prayerLogs,
  List<Map<String, dynamic>>? kazaTrackers,
  List<Map<String, dynamic>>? kazaLogs,
}) {
  return BootstrapRestoreResponse(
    snapshotCursor: serverCursor,
    nextSinceCursor: serverCursor,
    hasMore: false,
    tables: BootstrapRestoreTables(
      appSettings: appSettings ?? [_settingRow()],
      trackerCategories: trackerCategories ?? [_categoryRow()],
      trackerItems: trackerItems ?? [_itemRow()],
      dailyAmalLogs: dailyAmalLogs ?? [_dailyAmalLogRow()],
      dhikrItems: dhikrItems ?? const [],
      dhikrLogs: dhikrLogs ?? const [],
      readingItems: const [],
      readingLogs: const [],
      reflectionLogs: const [],
      duaUserStates: const [],
      reminderCategories: reminderCategories ?? [_reminderCategoryRow()],
      reminderRules: reminderRules ?? [_reminderRuleRow()],
      prayerLogs: prayerLogs ?? const [],
      kazaTrackers: kazaTrackers ?? const [],
      kazaLogs: kazaLogs ?? const [],
    ),
  );
}

Map<String, dynamic> _settingRow({
  String remoteId = _settingRemoteId,
  String key = 'app.theme',
  String value = 'iamLight',
  int version = 3,
  DateTime? deletedAt,
}) {
  return {
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 10,
    'key': key,
    'value': value,
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': version,
    'source_device_id': _deviceId,
  };
}

Map<String, dynamic> _categoryRow({
  String remoteId = _categoryRemoteId,
  String name = 'Remote category',
  String section = 'daily_amal',
  int version = 4,
  DateTime? deletedAt,
}) {
  return {
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 11,
    'section': section,
    'name': name,
    'description': null,
    'icon_key': 'school',
    'color_token': 'amal',
    'sort_order': 1,
    'is_default': false,
    'is_archived': deletedAt != null,
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': version,
    'source_device_id': _deviceId,
  };
}

Map<String, dynamic> _itemRow({
  String remoteId = _itemRemoteId,
  String categoryRemoteId = _categoryRemoteId,
  String title = 'Remote item',
  String section = 'daily_amal',
  String trackerType = 'boolean',
  int version = 5,
  DateTime? deletedAt,
}) {
  return {
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 12,
    'section': section,
    'category_remote_id': categoryRemoteId,
    'category_id': categoryRemoteId,
    'title': title,
    'description': null,
    'tracker_type': trackerType,
    'target_value': null,
    'unit': null,
    'icon_key': 'checklist',
    'color_token': 'amal',
    'sort_order': 1,
    'is_default': false,
    'is_favorite': false,
    'is_archived': deletedAt != null,
    'reminder_enabled': false,
    'routine_slot': null,
    'metadata_json': null,
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': version,
    'source_device_id': _deviceId,
  };
}

Map<String, dynamic> _dhikrLogRow({
  String remoteId = _dhikrLogRemoteId,
  String dhikrItemRemoteId = _dhikrItemRemoteId,
  DateTime? deletedAt,
}) {
  return {
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 14,
    'dhikr_item_id': dhikrItemRemoteId,
    'dhikr_item_remote_id': dhikrItemRemoteId,
    'tracker_item_id': dhikrItemRemoteId,
    'tracker_item_remote_id': dhikrItemRemoteId,
    'local_date': DateTime.utc(2026, 6, 3).toIso8601String(),
    'log_date': DateTime.utc(2026, 6, 3).toIso8601String(),
    'target_count': 99,
    'completed_count': 33,
    'current_count': 33,
    'session_count': 4,
    'is_completed': false,
    'logged_at': _updatedAt.toIso8601String(),
    'completed_at': null,
    'note': 'restored dhikr count',
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': 2,
    'source_device_id': _deviceId,
  };
}

Map<String, dynamic> _dailyAmalLogRow({
  String remoteId = _dailyLogRemoteId,
  String trackerItemRemoteId = _itemRemoteId,
  DateTime? deletedAt,
}) {
  return {
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 13,
    'tracker_item_id': trackerItemRemoteId,
    'tracker_item_remote_id': trackerItemRemoteId,
    'local_date': DateTime.utc(2026, 6, 3).toIso8601String(),
    'completed_value': 1,
    'is_completed': true,
    'logged_at': _updatedAt.toIso8601String(),
    'completed_at': _updatedAt.toIso8601String(),
    'note': 'restored completion',
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': 2,
    'source_device_id': _deviceId,
  };
}

Map<String, dynamic> _reminderCategoryRow({
  String remoteId = _reminderCategoryRemoteId,
  String name = 'Custom restore reminders',
  int version = 3,
  DateTime? deletedAt,
}) {
  return {
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 15,
    'name': name,
    'icon_key': 'alarm',
    'color_token': 'reminder',
    'is_default': false,
    'sort_order': 7,
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': version,
    'source_device_id': _deviceId,
  };
}

Map<String, dynamic> _reminderRuleRow({
  String remoteId = _reminderRuleRemoteId,
  String categoryRemoteId = _reminderCategoryRemoteId,
  bool isEnabled = true,
  DateTime? deletedAt,
}) {
  return {
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 16,
    'target_type': ReminderTargetType.custom.value,
    'target_id': 'restore_custom_reminder',
    'title': 'Restored reminder',
    'title_key': null,
    'description_key': null,
    'is_core': false,
    'can_disable': true,
    'delivery_mode': DeliveryMode.gentleBeep.value,
    'prayer_name': null,
    'fixed_time_minutes': 9 * 60,
    'offset_minutes': null,
    'repeat_days': '1,2,3,4,5,6,7',
    'snooze_policy': SnoozePolicy.disabled.value,
    'vibration_enabled': true,
    'sound_key': 'gentle',
    'schedule_type': ReminderScheduleType.fixedTime.value,
    'hour': 9,
    'minute': 0,
    'days_of_week': '1,2,3,4,5,6,7',
    'anchor_prayer': null,
    'anchor_offset': null,
    'tone': ReminderTone.defaultTone.value,
    'is_enabled': isEnabled,
    'note': 'restore note',
    'category_id': categoryRemoteId,
    'category_remote_id': categoryRemoteId,
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': 4,
    'source_device_id': _deviceId,
  };
}

Future<void> _insertExistingSetting(
  AppDatabase database, {
  String remoteId = _settingRemoteId,
  String key = 'app.theme',
  required String value,
}) {
  return database
      .into(database.appSettings)
      .insert(
        AppSettingsCompanion.insert(
          key: key,
          value: value,
          remoteId: Value(remoteId),
          userId: const Value(_userId),
          syncStatus: const Value(SyncRecordStatuses.synced),
          createdAt: Value(_createdAt),
          updatedAt: Value(_updatedAt),
        ),
      );
}

Future<void> _insertExistingCategory(AppDatabase database) {
  return database
      .into(database.trackerCategories)
      .insert(
        TrackerCategoriesCompanion.insert(
          id: 'local-category-id',
          remoteId: const Value(_categoryRemoteId),
          userId: const Value(_userId),
          section: TrackerSection.dailyAmal.value,
          name: 'Local category',
          iconKey: 'school',
          colorToken: 'amal',
          sortOrder: 1,
          syncStatus: const Value(SyncRecordStatuses.synced),
          createdAt: Value(_createdAt),
          updatedAt: Value(_updatedAt),
        ),
      );
}

Future<void> _insertExistingItem(
  AppDatabase database, {
  required String title,
  String syncStatus = SyncRecordStatuses.synced,
}) {
  return database
      .into(database.trackerItems)
      .insert(
        TrackerItemsCompanion.insert(
          id: 'local-item-id',
          remoteId: const Value(_itemRemoteId),
          userId: const Value(_userId),
          section: TrackerSection.dailyAmal.value,
          categoryId: 'local-category-id',
          title: title,
          trackerType: TrackerType.boolean.value,
          iconKey: 'checklist',
          colorToken: 'amal',
          sortOrder: 1,
          syncStatus: Value(syncStatus),
          createdAt: Value(_createdAt),
          updatedAt: Value(_updatedAt),
        ),
      );
}

Future<void> _insertExtraCategory(AppDatabase database) {
  return database
      .into(database.trackerCategories)
      .insert(
        TrackerCategoriesCompanion.insert(
          id: 'extra',
          remoteId: const Value('extra'),
          section: TrackerSection.dailyAmal.value,
          name: 'Extra local category',
          iconKey: 'school',
          colorToken: 'amal',
          sortOrder: 99,
        ),
      );
}

Future<TrackerCategory> _categoryByRemoteId(
  AppDatabase database,
  String remoteId,
) {
  return (database.select(
    database.trackerCategories,
  )..where((row) => row.remoteId.equals(remoteId))).getSingle();
}

Future<TrackerItem> _itemByRemoteId(AppDatabase database, String remoteId) {
  return (database.select(
    database.trackerItems,
  )..where((row) => row.remoteId.equals(remoteId))).getSingle();
}

Future<ReminderCategory> _reminderCategoryByRemoteId(
  AppDatabase database,
  String remoteId,
) {
  return (database.select(
    database.reminderCategories,
  )..where((row) => row.remoteId.equals(remoteId))).getSingle();
}

Map<String, dynamic> _prayerLogRow({
  String remoteId = '30000000-0000-4000-8000-000000000098',
  DateTime? deletedAt,
  String prayerKey = 'fajr',
  String fardStatus = 'prayed',
}) {
  return {
    'id': remoteId,
    'remote_id': remoteId,
    'server_version': 20,
    'local_date': DateTime.utc(2026, 6, 3).toIso8601String(),
    'prayer_key': prayerKey,
    'fard_rakat': 2,
    'fard_status': fardStatus,
    'punctuality_status': 'on_time',
    'jamaat_status': 'alone',
    'sunnah_before_rakat': 2,
    'sunnah_before_status': 'prayed',
    'sunnah_after_rakat': 0,
    'sunnah_after_status': 'not_applicable',
    'witr_rakat': 0,
    'witr_status': 'not_applicable',
    'is_jumuah': false,
    'jumuah_status': 'not_marked',
    'is_archived': false,
    'note': 'restored prayer log note',
    'logged_at': _updatedAt.toIso8601String(),
    'completed_at': _updatedAt.toIso8601String(),
    'created_at': _createdAt.toIso8601String(),
    'updated_at': _updatedAt.toIso8601String(),
    'deleted_at': deletedAt?.toIso8601String(),
    'version': 2,
    'source_device_id': _deviceId,
    'user_id': _userId,
  };
}
