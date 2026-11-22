import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/local_account_data_cleanup_service.dart';
import 'package:islamic_amal_tracker_v2/core/restore/application/bootstrap_restore_gate.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';

void main() {
  late AppDatabase database;
  late LocalAccountDataCleanupService service;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    service = LocalAccountDataCleanupService(database: database);
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'sign-out purge removes account state and keeps installation identity',
    () async {
      await database.customStatement(
        "INSERT INTO sync_metadata (key, value, updated_at) VALUES "
        "(?, 'device-1', 1), (?, 'user-1', 1), "
        "('attached_cloud_user_id', 'user-1', 1), "
        "(?, 'cursor-1', 1), ('smart_suggestion.state.test', 'private', 1)",
        [
          SyncMetadataKeys.deviceId,
          SyncMetadataKeys.currentUserId,
          SyncMetadataKeys.lastPullCursor,
        ],
      );
      await database.customStatement(
        "INSERT INTO app_settings "
        "(key, remote_id, user_id, value, sync_status, created_at, "
        "updated_at, version) VALUES "
        "('private-setting', 'remote-setting', 'user-1', 'private-value', "
        "'synced', 1, 1, 1)",
      );
      await database.customStatement(
        "INSERT INTO prayer_time_caches "
        "(date, latitude, longitude, calculation_method, madhab, "
        "high_latitude_rule, timezone, method_name, fajr, sunrise, dhuhr, "
        "asr, maghrib, isha) VALUES "
        "(1, 23.8103, 90.4125, 'muslimWorldLeague', 'hanafi', 'middleOfTheNight', "
        "'Asia/Dhaka', 'private-location', '05:00', '06:00', '12:00', "
        "'15:30', '18:00', '19:30')",
      );
      await database.customStatement(
        "INSERT INTO sync_outbox "
        "(id, operation_id, table_name, record_remote_id, operation_type, "
        "payload_json, created_at, attempt_count, status) VALUES "
        "('outbox-1', 'operation-1', 'app_settings', 'remote-setting', "
        "'upsert', '{\"user_id\":\"user-1\"}', 1, 0, 'synced')",
      );
      await database.customStatement(
        "INSERT INTO sync_conflicts "
        "(id, operation_id, table_name, record_remote_id, operation_type, "
        "server_version, local_payload_json, server_payload_json, "
        "resolution_status, created_at) VALUES "
        "('conflict-1', 'operation-1', 'app_settings', 'remote-setting', "
        "'upsert', 2, '{}', '{}', 'resolved', 1)",
      );

      await service.clearForSignOut();

      expect(await database.select(database.appSettings).get(), isEmpty);
      expect(await database.select(database.prayerTimeCaches).get(), isEmpty);
      expect(await database.select(database.syncOutbox).get(), isEmpty);
      expect(await database.select(database.syncConflicts).get(), isEmpty);

      // Only installation-scoped keys survive: the device id and the version
      // of the bundled dua content (not account data).
      final metadata = {
        for (final row in await database.select(database.syncMetadata).get())
          row.key: row.value,
      };
      expect(
        metadata.keys,
        unorderedEquals([SyncMetadataKeys.deviceId, duaContentVersionKey]),
      );
      expect(metadata[SyncMetadataKeys.deviceId], 'device-1');

      final prayerDefinitions = await database
          .select(database.prayerDefinitions)
          .get();
      final duaEntries = await database.select(database.duaEntries).get();
      expect(prayerDefinitions, isNotEmpty);
      expect(duaEntries, isNotEmpty);

      final nextAccountDecision = await BootstrapRestoreGate(
        database: database,
      ).evaluate(signedInUserId: 'user-2');
      expect(
        nextAccountDecision.state,
        BootstrapRestoreEligibilityState.freshLocalDatabase,
      );
      expect(nextAccountDecision.shouldRunBootstrapRestore, isTrue);
    },
  );

  test('sign-out purge reseeds anonymous local-only defaults', () async {
    await database.customStatement(
      "UPDATE tracker_categories SET user_id = 'user-1', "
      "sync_status = 'synced'",
    );
    await database.customStatement(
      "UPDATE reminder_rules SET user_id = 'user-1', sync_status = 'synced'",
    );

    await service.clearForSignOut();

    final categories = await database.select(database.trackerCategories).get();
    final reminders = await database.select(database.reminderRules).get();

    expect(categories, isNotEmpty);
    expect(categories.every((row) => row.userId == null), isTrue);
    expect(
      categories.every((row) => row.syncStatus == SyncRecordStatuses.localOnly),
      isTrue,
    );
    expect(reminders, isNotEmpty);
    expect(reminders.every((row) => row.userId == null), isTrue);
    expect(
      reminders.every((row) => row.syncStatus == SyncRecordStatuses.localOnly),
      isTrue,
    );
  });

  for (final status in ['pending', 'failed', 'syncing', 'conflict']) {
    test(
      'logout guard retains $status outbox work and its local row',
      () async {
        await database.customStatement(
          "INSERT INTO app_settings "
          "(key, remote_id, user_id, value, sync_status, created_at, "
          "updated_at, version) VALUES "
          "('private-setting', 'remote-setting', 'user-1', 'private-value', "
          "'$status', 1, 1, 1)",
        );
        await database.customStatement(
          "INSERT INTO sync_outbox "
          "(id, operation_id, table_name, record_remote_id, operation_type, "
          "payload_json, created_at, attempt_count, status) VALUES "
          "('outbox-1', 'operation-1', 'app_settings', 'remote-setting', "
          "'upsert', '{\"user_id\":\"user-1\"}', 1, 0, '$status')",
        );

        await expectLater(service.clearForSignOut(), throwsA(anything));

        expect(await database.select(database.syncOutbox).get(), hasLength(1));
        final settings = await database.select(database.appSettings).get();
        expect(settings, hasLength(1));
        expect(settings.single.value, 'private-value');
      },
    );
  }

  test('phone settings stay after sign-out as guest settings', () async {
    await database.customStatement(
      "INSERT INTO app_settings "
      "(key, remote_id, user_id, value, sync_status, created_at, "
      "updated_at, version) VALUES "
      "('onboarding.completed', 'r1', 'user-1', 'true', 'synced', 1, 1, 1), "
      "('app.locale', 'r2', 'user-1', 'en', 'synced', 1, 1, 1), "
      "('prayer.time.latitude', 'r3', 'user-1', '22.8', 'synced', 1, 1, 1), "
      "('profile.gender', 'r4', 'user-1', 'sister', 'synced', 1, 1, 1)",
    );

    await service.clearForSignOut();

    final settings = {
      for (final row in await database.select(database.appSettings).get())
        row.key: row,
    };
    expect(settings.keys.toSet(), {
      'onboarding.completed',
      'app.locale',
      'prayer.time.latitude',
    });
    expect(settings['app.locale']!.value, 'en');
    for (final row in settings.values) {
      expect(row.userId, isNull);
      expect(row.syncStatus, SyncStatus.localOnly.value);
      expect(['r1', 'r2', 'r3'], isNot(contains(row.remoteId)));
    }
  });

  test('which settings count as the phone\'s', () {
    expect(isPhoneSettingKeptOnSignOut('onboarding.completed'), isTrue);
    expect(isPhoneSettingKeptOnSignOut('app.theme'), isTrue);
    expect(isPhoneSettingKeptOnSignOut('arabic_font.size'), isTrue);
    expect(isPhoneSettingKeptOnSignOut('prayer.time.offset.fajr'), isTrue);
    expect(isPhoneSettingKeptOnSignOut('profile.gender'), isFalse);
    expect(isPhoneSettingKeptOnSignOut('weekly_review'), isFalse);
    expect(isPhoneSettingKeptOnSignOut('prayer.excused_period_start'), isFalse);
  });

  test('logout guard retains an unresolved sync conflict', () async {
    await database.customStatement(
      "INSERT INTO sync_conflicts "
      "(id, operation_id, table_name, record_remote_id, operation_type, "
      "server_version, local_payload_json, server_payload_json, "
      "resolution_status, created_at) VALUES "
      "('conflict-1', 'operation-1', 'app_settings', 'remote-setting', "
      "'upsert', 2, '{}', '{}', 'pending', 1)",
    );

    await expectLater(service.clearForSignOut(), throwsA(anything));
    expect(await database.select(database.syncConflicts).get(), hasLength(1));
  });

  test('sign-out purge removes the day planner tables', () async {
    await database.customStatement(
      "INSERT INTO life_categories (id, remote_id, name, icon_key, color_key, "
      "sync_status, created_at, updated_at) VALUES "
      "('cat-1', 'r-cat-1', 'Hifz', 'book', 'teal', 'local_only', 1, 1)",
    );
    await database.customStatement(
      "INSERT INTO plan_blocks (id, remote_id, title, category, start_anchor, "
      "start_minutes, end_anchor, end_minutes, sync_status, created_at, "
      "updated_at) VALUES ('block-1', 'r-block-1', 'Math', 'study', 'fixed', "
      "540, 'fixed', 600, 'local_only', 1, 1)",
    );
    await database.customStatement(
      "INSERT INTO block_day_statuses (id, remote_id, block_id, day, status, "
      "sync_status, created_at, updated_at) VALUES ('status-1', 'r-status-1', "
      "'block-1', '2026-10-28', 'done', 'local_only', 1, 1)",
    );

    await service.clearForSignOut();

    expect(await database.select(database.blockDayStatuses).get(), isEmpty);
    expect(await database.select(database.planBlocks).get(), isEmpty);
    expect(await database.select(database.lifeCategories).get(), isEmpty);
  });

  test('sign-out purge removes goals, milestones and tasks', () async {
    await database.customStatement(
      "INSERT INTO goals (id, remote_id, title, sync_status, created_at, "
      "updated_at) VALUES ('goal-1', 'goal-1', 'Learn Flutter', "
      "'local_only', 1, 1)",
    );
    await database.customStatement(
      "INSERT INTO goal_milestones (id, remote_id, goal_id, title, "
      "sync_status, created_at, updated_at) VALUES ('m-1', 'm-1', 'goal-1', "
      "'Dart basics', 'local_only', 1, 1)",
    );
    await database.customStatement(
      "INSERT INTO plan_tasks (id, remote_id, title, goal_id, day, "
      "sync_status, created_at, updated_at) VALUES ('task-1', 'task-1', "
      "'Chapter 3', 'goal-1', '2026-11-01', 'local_only', 1, 1)",
    );

    await service.clearForSignOut();

    expect(await database.select(database.planTasks).get(), isEmpty);
    expect(await database.select(database.goalMilestones).get(), isEmpty);
    expect(await database.select(database.goals).get(), isEmpty);
  });

  test('sign-out purge removes weekly reviews', () async {
    await database.customStatement(
      "INSERT INTO weekly_reviews (id, remote_id, week_start, focus_goal_ids, "
      "went_well, sync_status, created_at, updated_at) VALUES ('r-1', 'r-1', "
      "'2026-10-31', '[]', 'Fajr on time', 'local_only', 1, 1)",
    );

    await service.clearForSignOut();

    expect(await database.select(database.weeklyReviews).get(), isEmpty);
  });

  test('sign-out purge removes focus sessions', () async {
    await database.customStatement(
      "INSERT INTO focus_sessions (id, remote_id, day, mode, source, "
      "focus_seconds, interruptions, sync_status, created_at, updated_at) "
      "VALUES ('f-1', 'f-1', '2026-11-02', 'manual', 'manual', 3600, 0, "
      "'local_only', 1, 1)",
    );

    await service.clearForSignOut();

    expect(await database.select(database.focusSessions).get(), isEmpty);
  });
}
