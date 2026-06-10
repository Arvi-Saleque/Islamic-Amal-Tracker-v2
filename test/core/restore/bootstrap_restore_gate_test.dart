import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/restore/application/bootstrap_restore_gate.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';

void main() {
  group('BootstrapRestoreGate', () {
    late AppDatabase database;
    late SyncMetadataDao metadataDao;
    late BootstrapRestoreGate gate;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      metadataDao = SyncMetadataDao(database);
      gate = BootstrapRestoreGate(database: database, metadataDao: metadataDao);
    });

    tearDown(() async {
      await database.close();
    });

    test('fresh DB returns freshLocalDatabase and allows bootstrap', () async {
      final decision = await gate.evaluate(signedInUserId: _userId);

      expect(
        decision.state,
        BootstrapRestoreEligibilityState.freshLocalDatabase,
      );
      expect(decision.shouldRunBootstrapRestore, isTrue);
      expect(decision.freshLocalDatabase, isTrue);
    });

    test(
      'seed rows without source device still allow fresh bootstrap',
      () async {
        await database
            .into(database.trackerCategories)
            .insert(
              TrackerCategoriesCompanion.insert(
                id: 'seed-category',
                section: TrackerSection.dailyAmal.value,
                name: 'Seed category',
                iconKey: 'school',
                colorToken: 'amal',
                sortOrder: 1,
              ),
            );

        final decision = await gate.evaluate(signedInUserId: _userId);

        expect(
          decision.state,
          BootstrapRestoreEligibilityState.freshLocalDatabase,
        );
        expect(decision.shouldRunBootstrapRestore, isTrue);
      },
    );

    test(
      'same user already restored returns sameUserAlreadyRestored',
      () async {
        await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
        await metadataDao.setValue(
          SyncMetadataKeys.lastFullRestoreAt,
          '2026-06-02T10:00:00.000Z',
        );
        await metadataDao.setValue(SyncMetadataKeys.lastPullCursor, '42');

        final decision = await gate.evaluate(signedInUserId: _userId);

        expect(
          decision.state,
          BootstrapRestoreEligibilityState.sameUserAlreadyRestored,
        );
        expect(decision.shouldRunBootstrapRestore, isFalse);
        expect(decision.lastFullRestoreAt, isNotNull);
      },
    );

    test(
      'same user with cursor but no full restore allows fresh bootstrap',
      () async {
        await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
        await metadataDao.setValue(SyncMetadataKeys.lastPullCursor, '42');

        final decision = await gate.evaluate(signedInUserId: _userId);

        expect(
          decision.state,
          BootstrapRestoreEligibilityState.freshLocalDatabase,
        );
        expect(decision.shouldRunBootstrapRestore, isTrue);
      },
    );

    test(
      'same user with no cursor and no local data allows fresh bootstrap',
      () async {
        await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);

        final decision = await gate.evaluate(signedInUserId: _userId);

        expect(
          decision.state,
          BootstrapRestoreEligibilityState.freshLocalDatabase,
        );
        expect(decision.shouldRunBootstrapRestore, isTrue);
        expect(decision.freshLocalDatabase, isTrue);
      },
    );

    test('same user pending outbox prevents automatic bootstrap', () async {
      await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
      await _insertOutboxOperation(database, userId: _userId);

      final decision = await gate.evaluate(signedInUserId: _userId);

      expect(
        decision.state,
        BootstrapRestoreEligibilityState.sameUserNeedsNormalPull,
      );
      expect(decision.shouldRunBootstrapRestore, isFalse);
      expect(decision.unsyncedOutboxCount, 1);
    });

    test(
      'different current user with local data returns differentUserLocalDataExists',
      () async {
        await metadataDao.setValue(
          SyncMetadataKeys.currentUserId,
          _otherUserId,
        );
        await _insertTrackerCategory(database, userId: _otherUserId);

        final decision = await gate.evaluate(signedInUserId: _userId);

        expect(
          decision.state,
          BootstrapRestoreEligibilityState.differentUserLocalDataExists,
        );
        expect(decision.shouldRunBootstrapRestore, isFalse);
        expect(decision.otherUserRowCount, 1);
      },
    );

    test(
      'anonymous offline data returns localUnsyncedAnonymousDataExists',
      () async {
        await _insertTrackerCategory(
          database,
          userId: null,
          sourceDeviceId: _deviceId,
        );

        final decision = await gate.evaluate(signedInUserId: _userId);

        expect(
          decision.state,
          BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
        );
        expect(decision.shouldRunBootstrapRestore, isFalse);
        expect(decision.anonymousUserDataRowCount, 1);
      },
    );

    test(
      'anonymous local_only tracker_item with null sourceDeviceId returns localUnsyncedAnonymousDataExists',
      () async {
        await database
            .into(database.trackerItems)
            .insert(
              TrackerItemsCompanion.insert(
                id: 'test-item-anon',
                remoteId: const Value('40000000-0000-4000-8000-000000000001'),
                userId: const Value(null),
                section: 'custom',
                categoryId: 'some_cat',
                title: 'Custom Tracker',
                trackerType: 'daily',
                iconKey: 'icon',
                colorToken: 'color',
                sortOrder: 1,
                isDefault: const Value(false),
                sourceDeviceId: const Value(null),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );

        final decision = await gate.evaluate(signedInUserId: _userId);

        expect(
          decision.state,
          BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
        );
        expect(decision.shouldRunBootstrapRestore, isFalse);
        expect(decision.anonymousUserDataRowCount, 1);
      },
    );

    test(
      'anonymous local_only prayer_log with null sourceDeviceId returns localUnsyncedAnonymousDataExists',
      () async {
        await database
            .into(database.prayerLogs)
            .insert(
              PrayerLogsCompanion.insert(
                id: 'test-prayer-anon',
                remoteId: const Value('40000000-0000-4000-8000-000000000002'),
                userId: const Value(null),
                prayerDate: DateTime.now().toUtc(),
                prayerName: 'fajr',
                fardRakat: 2,
                fardStatus: const Value('completed'),
                sourceDeviceId: const Value(null),
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );

        final decision = await gate.evaluate(signedInUserId: _userId);

        expect(
          decision.state,
          BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
        );
        expect(decision.shouldRunBootstrapRestore, isFalse);
        expect(decision.anonymousUserDataRowCount, 1);
      },
    );

    test('device-local prayer placeholders allow fresh bootstrap', () async {
      await database
          .into(database.prayerLogs)
          .insert(
            PrayerLogsCompanion.insert(
              id: 'test-prayer-placeholder',
              remoteId: const Value('40000000-0000-4000-8000-000000000003'),
              userId: const Value(null),
              prayerDate: DateTime.now().toUtc(),
              prayerName: 'fajr',
              fardRakat: 2,
              sourceDeviceId: const Value(_deviceId),
              syncStatus: const Value(SyncRecordStatuses.localOnly),
            ),
          );

      final decision = await gate.evaluate(signedInUserId: _userId);

      expect(
        decision.state,
        BootstrapRestoreEligibilityState.freshLocalDatabase,
      );
      expect(decision.shouldRunBootstrapRestore, isTrue);
      expect(decision.anonymousUserDataRowCount, 0);
    });

    test('fresh generated defaults allow fresh bootstrap', () async {
      await database
          .into(database.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              key: 'onboarding.completed',
              remoteId: const Value('40000000-0000-4000-8000-000000000004'),
              userId: const Value(null),
              value: 'false',
              syncStatus: const Value(SyncRecordStatuses.localOnly),
              sourceDeviceId: const Value(null),
            ),
          );
      await _insertTrackerCategory(
        database,
        userId: null,
        sourceDeviceId: _deviceId,
        isDefault: true,
      );
      await database
          .into(database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: 'test-default-item',
              remoteId: const Value('40000000-0000-4000-8000-000000000005'),
              userId: const Value(null),
              section: TrackerSection.dailyAmal.value,
              categoryId: 'test-category-anonymous',
              title: 'Default Tracker',
              trackerType: 'daily',
              iconKey: 'icon',
              colorToken: 'color',
              sortOrder: 1,
              isDefault: const Value(true),
              sourceDeviceId: const Value(_deviceId),
              syncStatus: const Value(SyncRecordStatuses.localOnly),
            ),
          );
      await database
          .into(database.reminderCategories)
          .insert(
            ReminderCategoriesCompanion.insert(
              id: 'test-default-reminder-category',
              remoteId: const Value('40000000-0000-4000-8000-000000000006'),
              userId: const Value(null),
              name: 'Prayer',
              isDefault: const Value(true),
              sourceDeviceId: const Value(_deviceId),
              syncStatus: const Value(SyncRecordStatuses.localOnly),
            ),
          );
      await database
          .into(database.reminderRules)
          .insert(
            ReminderRulesCompanion.insert(
              id: 'test-core-reminder-rule',
              remoteId: const Value('40000000-0000-4000-8000-000000000007'),
              userId: const Value(null),
              targetType: 'prayer',
              targetId: 'fajr',
              title: 'Fajr',
              isCore: const Value(true),
              sourceDeviceId: const Value(_deviceId),
              syncStatus: const Value(SyncRecordStatuses.localOnly),
            ),
          );

      final decision = await gate.evaluate(signedInUserId: _userId);

      expect(
        decision.state,
        BootstrapRestoreEligibilityState.freshLocalDatabase,
      );
      expect(decision.shouldRunBootstrapRestore, isTrue);
      expect(decision.anonymousUserDataRowCount, 0);
    });

    test('device-local marked prayer blocks fresh bootstrap', () async {
      await database
          .into(database.prayerLogs)
          .insert(
            PrayerLogsCompanion.insert(
              id: 'test-prayer-marked',
              remoteId: const Value('40000000-0000-4000-8000-000000000008'),
              userId: const Value(null),
              prayerDate: DateTime.now().toUtc(),
              prayerName: 'fajr',
              fardRakat: 2,
              fardStatus: const Value('missed'),
              sourceDeviceId: const Value(_deviceId),
              syncStatus: const Value(SyncRecordStatuses.localOnly),
            ),
          );

      final decision = await gate.evaluate(signedInUserId: _userId);

      expect(
        decision.state,
        BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
      );
      expect(decision.shouldRunBootstrapRestore, isFalse);
      expect(decision.anonymousUserDataRowCount, 1);
    });

    test(
      'empty prayer placeholder without source device allows bootstrap',
      () async {
        await database
            .into(database.prayerLogs)
            .insert(
              PrayerLogsCompanion.insert(
                id: 'test-prayer-empty-no-device',
                remoteId: const Value('40000000-0000-4000-8000-000000000010'),
                userId: const Value(null),
                prayerDate: DateTime.now().toUtc(),
                prayerName: 'fajr',
                fardRakat: 2,
                syncStatus: const Value(SyncRecordStatuses.localOnly),
              ),
            );

        final decision = await gate.evaluate(signedInUserId: _userId);

        expect(
          decision.state,
          BootstrapRestoreEligibilityState.freshLocalDatabase,
        );
        expect(decision.shouldRunBootstrapRestore, isTrue);
        expect(decision.anonymousUserDataRowCount, 0);
      },
    );

    test('device-local custom tracker item blocks fresh bootstrap', () async {
      await database
          .into(database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: 'test-custom-device-item',
              remoteId: const Value('40000000-0000-4000-8000-000000000009'),
              userId: const Value(null),
              section: 'custom',
              categoryId: 'some_cat',
              title: 'Custom Tracker',
              trackerType: 'daily',
              iconKey: 'icon',
              colorToken: 'color',
              sortOrder: 1,
              isDefault: const Value(false),
              sourceDeviceId: const Value(_deviceId),
              syncStatus: const Value(SyncRecordStatuses.localOnly),
            ),
          );

      final decision = await gate.evaluate(signedInUserId: _userId);

      expect(
        decision.state,
        BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
      );
      expect(decision.shouldRunBootstrapRestore, isFalse);
      expect(decision.anonymousUserDataRowCount, 1);
    });

    test('anonymous outbox returns localUnsyncedAnonymousDataExists', () async {
      await _insertOutboxOperation(database, userId: null);

      final decision = await gate.evaluate(signedInUserId: _userId);

      expect(
        decision.state,
        BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
      );
      expect(decision.shouldRunBootstrapRestore, isFalse);
      expect(decision.unsyncedOutboxCount, 1);
    });
  });
}

const _userId = '123e4567-e89b-42d3-a456-426614174099';
const _otherUserId = '123e4567-e89b-42d3-a456-426614174088';
const _deviceId = '123e4567-e89b-42d3-a456-426614174001';

Future<void> _insertTrackerCategory(
  AppDatabase database, {
  required String? userId,
  String? sourceDeviceId,
  bool isDefault = false,
}) {
  return database
      .into(database.trackerCategories)
      .insert(
        TrackerCategoriesCompanion.insert(
          id: 'test-category-${userId ?? 'anonymous'}',
          section: TrackerSection.dailyAmal.value,
          name: 'Test Category',
          iconKey: 'star',
          colorToken: 'amal',
          sortOrder: 1,
          userId: Value(userId),
          isDefault: Value(isDefault),
          sourceDeviceId: Value(sourceDeviceId),
        ),
      );
}

Future<void> _insertOutboxOperation(
  AppDatabase database, {
  required String? userId,
}) {
  return SyncOutboxDao(database).insertOperation(
    tableName: 'tracker_items',
    recordRemoteId: '30000000-0000-4000-8000-000000000010',
    operationType: SyncOperationTypes.upsert,
    payloadJson: jsonEncode({
      'remote_id': '30000000-0000-4000-8000-000000000010',
      'title': 'Test Item',
      'tracker_type': 'daily',
      'user_id': userId,
    }),
  );
}
