import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_date_utils.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/data/sync/dua_user_state_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/sync/kaza_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/sync/prayer_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/sync/reminder_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/sync/settings_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/daily_amal_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/dhikr_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/reading_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/reflection_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/tracker_sync_mapper.dart';

const _remoteId = '123e4567-e89b-42d3-a456-426614174000';
const _otherRemoteId = '223e4567-e89b-42d3-a456-426614174000';
const _userId = 'user_1';
const _deviceId = 'device_xyz';
final _createdAt = DateTime.utc(2026, 5, 16, 4, 30);
final _updatedAt = DateTime.utc(2026, 5, 16, 5, 45);
final _deletedAt = DateTime.utc(2026, 5, 17, 6);
final _logDate = DateTime.utc(2026, 5, 16);

void main() {
  group('sync mapper payload contracts', () {
    test('PrayerSyncMapper emits stable backend payload fields', () {
      final log = PrayerLog(
        id: 'local_prayer_1',
        remoteId: _remoteId,
        userId: _userId,
        prayerDate: _logDate,
        prayerName: PrayerName.fajr.value,
        fardRakat: 2,
        fardStatus: FardStatus.prayed.value,
        punctualityStatus: PunctualityStatus.onTime.value,
        jamaatStatus: JamaatStatus.alone.value,
        sunnahBeforeRakat: 2,
        sunnahBeforeStatus: SunnahStatus.prayed.value,
        sunnahAfterRakat: 0,
        sunnahAfterStatus: SunnahStatus.notApplicable.value,
        witrRakat: 0,
        witrStatus: WitrStatus.notApplicable.value,
        isJumuah: false,
        jumuahStatus: JumuahStatus.notMarked.value,
        note: 'short user note',
        loggedAt: _updatedAt,
        completedAt: _updatedAt,
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        version: 5,
        sourceDeviceId: _deviceId,
        isArchived: false,
      );

      const mapper = PrayerSyncMapper();
      final payload = mapper.toPayload(log);

      _expectCommonPayload(payload, version: 5);
      _expectStableRemoteId(mapper.toPayload(log), payload);
      expect(payload, containsPair('local_date', syncDateOnly(_logDate)));
      expect(payload, containsPair('prayer_key', PrayerName.fajr.value));
      expect(payload, containsPair('fard_status', FardStatus.prayed.value));
      expect(
        payload,
        containsPair('punctuality_status', PunctualityStatus.onTime.value),
      );
      expect(payload, containsPair('jamaat_status', JamaatStatus.alone.value));
      expect(
        payload,
        containsPair('sunnah_before_status', SunnahStatus.prayed.value),
      );
      expect(
        payload,
        containsPair('sunnah_after_status', SunnahStatus.notApplicable.value),
      );
      expect(
        payload,
        containsPair('witr_status', WitrStatus.notApplicable.value),
      );
      expect(
        payload,
        containsPair('jumuah_status', JumuahStatus.notMarked.value),
      );
      expect(payload, containsPair('fard_rakat', 2));
      expect(payload, containsPair('is_archived', false));
      _expectNoLocalOnlyFields(payload);
      _expectNoLocalizedUiLeak(payload);
      _expectNoValues(payload, const ['Fajr', 'Prayed', 'On time']);
    });

    test('DailyAmalSyncMapper omits snapshot cache fields', () {
      final log = DailyAmalLog(
        id: 'local_daily_1',
        remoteId: _remoteId,
        userId: _userId,
        trackerItemId: 'local_item_1',
        logDate: _logDate,
        snapshotItemTitle: 'Cached title',
        snapshotItemDescription: 'Cached description',
        snapshotItemCategoryId: 'cached_category',
        snapshotItemCategoryName: 'Cached category',
        snapshotCategoryIconKey: 'cached_icon',
        snapshotCategoryColorToken: 'cached_color',
        snapshotTrackerType: TrackerType.boolean.value,
        snapshotTargetValue: 1,
        snapshotUnit: 'day',
        snapshotItemIconKey: 'cached_item_icon',
        snapshotItemColorToken: 'cached_item_color',
        completedValue: 1,
        targetValueSnapshot: 1,
        unitSnapshot: 'day',
        trackerTypeSnapshot: TrackerType.boolean.value,
        itemTitleSnapshot: 'Computed item title',
        categoryNameSnapshot: 'Computed category',
        iconKeySnapshot: 'computed_icon',
        colorTokenSnapshot: 'computed_color',
        loggedAt: _updatedAt,
        completedAt: _updatedAt,
        isCompleted: true,
        note: 'brief note',
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        version: 2,
        sourceDeviceId: _deviceId,
      );

      const mapper = DailyAmalSyncMapper();
      final payload = mapper.toPayload(
        log,
        trackerItemRemoteId: _otherRemoteId,
      );

      _expectCommonPayload(payload, version: 2);
      _expectStableRemoteId(
        mapper.toPayload(log, trackerItemRemoteId: _otherRemoteId),
        payload,
      );
      expect(payload, containsPair('tracker_item_id', _otherRemoteId));
      expect(payload, containsPair('tracker_item_local_id', 'local_item_1'));
      expect(payload, containsPair('tracker_item_remote_id', _otherRemoteId));
      expect(payload, containsPair('local_date', syncDateOnly(_logDate)));
      expect(payload, containsPair('completed_value', 1));
      expect(payload, containsPair('is_completed', true));
      expect(payload['tracker_item_id'], isNot('local_item_1'));
      _expectNoLocalOnlyFields(payload);
      _expectNoCacheSnapshotFields(payload);
      _expectNoLocalizedUiLeak(payload);
    });

    test('DhikrSyncMapper maps log payload using internal values only', () {
      final log = DhikrLog(
        id: 'local_dhikr_log_1',
        remoteId: _remoteId,
        userId: _userId,
        trackerItemId: 'local_dhikr_item_1',
        logDate: _logDate,
        snapshotItemTitle: 'Cached dhikr title',
        snapshotTrackerType: TrackerType.counter.value,
        itemTitleSnapshot: 'Computed dhikr title',
        unitSnapshot: 'count',
        trackerTypeSnapshot: TrackerType.counter.value,
        loggedAt: _updatedAt,
        completedAt: _updatedAt,
        targetCount: 33,
        completedCount: 33,
        sessionCount: 3,
        note: 'brief note',
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        version: 3,
        sourceDeviceId: _deviceId,
      );

      const mapper = DhikrSyncMapper();
      final payload = mapper.toPayload(
        log,
        trackerItemRemoteId: _otherRemoteId,
      );

      _expectCommonPayload(payload, version: 3);
      _expectStableRemoteId(
        mapper.toPayload(log, trackerItemRemoteId: _otherRemoteId),
        payload,
      );
      expect(payload, containsPair('tracker_item_id', isNull));
      expect(
        payload,
        containsPair('tracker_item_local_id', 'local_dhikr_item_1'),
      );
      expect(payload, containsPair('tracker_item_remote_id', _otherRemoteId));
      expect(payload, containsPair('dhikr_item_id', _otherRemoteId));
      expect(
        payload,
        containsPair('dhikr_item_local_id', 'local_dhikr_item_1'),
      );
      expect(payload, containsPair('dhikr_item_remote_id', _otherRemoteId));
      expect(payload['tracker_item_id'], isNot('local_dhikr_item_1'));
      expect(payload['dhikr_item_id'], isNot('local_dhikr_item_1'));
      expect(payload, containsPair('local_date', syncDateOnly(_logDate)));
      expect(payload, containsPair('log_date', syncDateOnly(_logDate)));
      expect(payload, containsPair('target_count', 33));
      expect(payload, containsPair('count', 33));
      expect(payload, containsPair('completed_count', 33));
      expect(payload, isNot(contains('current_count')));
      expect(payload, containsPair('session_count', 3));
      expect(payload, isNot(contains('is_completed')));
      _expectNoLocalOnlyFields(payload);
      _expectNoCacheSnapshotFields(payload);
      _expectNoLocalizedUiLeak(payload);
      _expectNoValues(payload, const ['Counter', 'Completed']);
    });

    test('DhikrSyncMapper rejects log payload without parent remote ID', () {
      final log = DhikrLog(
        id: 'local_dhikr_log_1',
        remoteId: _remoteId,
        userId: _userId,
        trackerItemId: 'local_dhikr_item_1',
        logDate: _logDate,
        targetCount: 33,
        completedCount: 33,
        sessionCount: 3,
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        version: 3,
        sourceDeviceId: _deviceId,
      );

      const mapper = DhikrSyncMapper();

      expect(() => mapper.toPayload(log), throwsArgumentError);
    });

    test('DhikrSyncMapper maps dhikr item payload without display labels', () {
      final item = _trackerItem(
        section: TrackerSection.dhikr.value,
        trackerType: TrackerType.counter.value,
        unit: 'count',
      );

      const mapper = DhikrSyncMapper();
      final payload = mapper.itemToPayload(item);

      _expectCommonPayload(payload, version: 7);
      _expectTrackerItemPayload(payload, item);
      _expectNoLocalOnlyFields(payload);
      _expectNoLocalizedUiLeak(payload);
      _expectNoValues(payload, const ['Dhikr', 'Counter']);
    });

    test('ReadingSyncMapper maps reading log payload without cache fields', () {
      final log = ReadingLog(
        id: 'local_reading_log_1',
        remoteId: _remoteId,
        userId: _userId,
        trackerItemId: 'local_reading_item_1',
        logDate: _logDate,
        snapshotItemTitle: 'Cached reading title',
        snapshotTrackerType: TrackerType.readingProgress.value,
        itemTitleSnapshot: 'Computed reading title',
        categoryNameSnapshot: 'Computed category',
        iconKeySnapshot: 'computed_icon',
        colorTokenSnapshot: 'computed_color',
        targetValueSnapshot: 10,
        unitSnapshot: ReadingUnit.pages.value,
        trackerTypeSnapshot: TrackerType.readingProgress.value,
        loggedAt: _updatedAt,
        completedAt: null,
        readingType: ReadingType.quran.value,
        targetValue: 10,
        completedValue: 4,
        unit: ReadingUnit.pages.value,
        sourceName: 'source slug',
        startReference: '1',
        endReference: '4',
        durationMinutes: 20,
        note: 'brief note',
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        version: 4,
        sourceDeviceId: _deviceId,
      );

      const mapper = ReadingSyncMapper();
      final payload = mapper.toPayload(log);

      _expectCommonPayload(payload, version: 4);
      _expectStableRemoteId(mapper.toPayload(log), payload);
      expect(payload, containsPair('tracker_item_id', 'local_reading_item_1'));
      expect(payload, containsPair('log_date', syncDateOnly(_logDate)));
      expect(payload, containsPair('reading_type', ReadingType.quran.value));
      expect(payload, containsPair('unit', ReadingUnit.pages.value));
      expect(payload, containsPair('completed_value', 4));
      expect(payload, containsPair('duration_minutes', 20));
      _expectNoLocalOnlyFields(payload);
      _expectNoCacheSnapshotFields(payload);
      _expectNoLocalizedUiLeak(payload);
      _expectNoValues(payload, const ['Quran', 'Pages']);
    });

    test('ReadingSyncMapper maps reading item payload with stable enums', () {
      final item = _trackerItem(
        section: TrackerSection.reading.value,
        trackerType: TrackerType.readingProgress.value,
        unit: ReadingUnit.pages.value,
      );

      const mapper = ReadingSyncMapper();
      final payload = mapper.itemToPayload(item);

      _expectCommonPayload(payload, version: 7);
      _expectTrackerItemPayload(payload, item);
      expect(payload, containsPair('unit', ReadingUnit.pages.value));
      _expectNoLocalOnlyFields(payload);
      _expectNoLocalizedUiLeak(payload);
      _expectNoValues(payload, const ['Reading', 'Reading Progress', 'Pages']);
    });

    test('ReflectionSyncMapper maps private payload without logging it', () {
      final log = GunahLog(
        id: 'local_reflection_log_1',
        remoteId: _remoteId,
        userId: _userId,
        trackerItemId: 'local_reflection_item_1',
        logDate: _logDate,
        snapshotItemTitle: 'Cached reflection title',
        snapshotTrackerType: TrackerType.reflection.value,
        itemTitleSnapshot: 'Computed reflection title',
        trackerTypeSnapshot: TrackerType.reflection.value,
        loggedAt: _updatedAt,
        completedAt: null,
        status: GunahStatus.repented.value,
        resistanceCount: 1,
        note: 'private-placeholder-note',
        isPrivate: true,
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        version: 6,
        sourceDeviceId: _deviceId,
        reflectionType: 'daily_reflection',
      );

      const mapper = ReflectionSyncMapper();
      final payload = mapper.toPayload(log);

      _expectCommonPayload(payload, version: 6);
      _expectStableRemoteId(mapper.toPayload(log), payload);
      expect(payload, containsPair('local_date', '2026-05-16'));
      expect(payload, containsPair('content', 'private-placeholder-note'));
      expect(payload, containsPair('is_private', true));
      expect(
        payload['metadata_json'],
        isA<Map<String, dynamic>>()
            .having(
              (value) => value['tracker_item_local_id'],
              'tracker item local id',
              'local_reflection_item_1',
            )
            .having(
              (value) => value['status'],
              'status',
              GunahStatus.repented.value,
            )
            .having((value) => value['resistance_count'], 'resistance count', 1)
            .having(
              (value) => value['note'],
              'note',
              'private-placeholder-note',
            ),
      );
      _expectNoLocalOnlyFields(payload);
      _expectNoCacheSnapshotFields(payload);
      _expectNoLocalizedUiLeak(payload);
      _expectNoValues(payload, const ['Repented', 'Private']);
    });

    test('ReflectionSyncMapper does not contain payload debug logging', () {
      final source = File(
        'lib/src/features/tracker/data/sync/reflection_sync_mapper.dart',
      ).readAsStringSync();

      expect(source, isNot(contains('print(')));
      expect(source, isNot(contains('debugPrint(')));
      expect(source, isNot(contains('log(')));
      expect(source, isNot(contains('payloadJson')));
    });

    test('KazaSyncMapper maps tracker and log payloads', () {
      final tracker = KazaTracker(
        id: 'local_kaza_tracker_1',
        remoteId: _remoteId,
        userId: _userId,
        prayerName: PrayerName.asr.value,
        pendingCount: 5,
        completedCount: 2,
        dailyTarget: 1,
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        deletedAt: _deletedAt,
        version: 8,
        sourceDeviceId: _deviceId,
      );
      final log = KazaLog(
        id: 'local_kaza_log_1',
        remoteId: _otherRemoteId,
        userId: _userId,
        prayerName: PrayerName.asr.value,
        logDate: _logDate,
        count: 1,
        loggedAt: _updatedAt,
        note: 'brief note',
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        version: 2,
        sourceDeviceId: _deviceId,
      );

      const mapper = KazaSyncMapper();
      final trackerPayload = mapper.trackerToPayload(tracker);
      final logPayload = mapper.logToPayload(log);

      _expectCommonPayload(trackerPayload, version: 8, deletedAt: _deletedAt);
      _expectStableRemoteId(mapper.trackerToPayload(tracker), trackerPayload);
      expect(trackerPayload, containsPair('prayer_name', PrayerName.asr.value));
      expect(trackerPayload, containsPair('pending_count', 5));
      expect(trackerPayload, containsPair('completed_count', 2));
      expect(trackerPayload, containsPair('daily_target', 1));
      _expectNoLocalOnlyFields(trackerPayload);
      _expectNoLocalizedUiLeak(trackerPayload);

      _expectCommonPayload(logPayload, remoteId: _otherRemoteId, version: 2);
      expect(logPayload, containsPair('prayer_name', PrayerName.asr.value));
      expect(logPayload, containsPair('log_date', syncDateOnly(_logDate)));
      expect(logPayload, containsPair('count', 1));
      expect(
        logPayload,
        containsPair('logged_at', _updatedAt.toIso8601String()),
      );
      _expectNoLocalOnlyFields(logPayload);
      _expectNoLocalizedUiLeak(logPayload);
      _expectNoValues(logPayload, const ['Asr']);
    });

    test('ReminderSyncMapper maps rule and category payloads', () {
      final rule = ReminderRule(
        id: 'local_reminder_rule_1',
        remoteId: _remoteId,
        userId: _userId,
        targetType: ReminderTargetType.prayer.value,
        targetId: PrayerName.fajr.value,
        title: 'user reminder title',
        titleKey: 'reminder.core.fajr.title',
        descriptionKey: 'reminder.core.fajr.description',
        isCore: true,
        canDisable: true,
        deliveryMode: DeliveryMode.gentleBeep.value,
        prayerName: PrayerName.fajr.value,
        fixedTimeMinutes: 300,
        offsetMinutes: -10,
        repeatDays: '1,5',
        snoozePolicy: SnoozePolicy.fiveMinutes.value,
        vibrationEnabled: true,
        requireDhikrMission: false,
        soundKey: 'soft_chime',
        scheduleType: ReminderScheduleType.beforePrayerStart.value,
        hour: 5,
        minute: 0,
        daysOfWeek: '1,5',
        anchorPrayer: PrayerName.fajr.value,
        anchorOffset: -10,
        tone: ReminderTone.defaultTone.value,
        isEnabled: true,
        syncStatus: SyncRecordStatuses.pending,
        note: 'brief note',
        categoryId: 'category_remote_or_local',
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        version: 9,
        sourceDeviceId: _deviceId,
      );
      final category = ReminderCategory(
        id: 'local_reminder_category_1',
        remoteId: _otherRemoteId,
        userId: _userId,
        name: 'user category name',
        iconKey: 'alarm',
        colorToken: 'reminder',
        isDefault: false,
        sortOrder: 3,
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        deletedAt: _deletedAt,
        version: 4,
        sourceDeviceId: _deviceId,
      );

      const mapper = ReminderSyncMapper();
      final rulePayload = mapper.ruleToPayload(
        rule,
        categoryRemoteId: _otherRemoteId,
      );
      final categoryPayload = mapper.categoryToPayload(category);

      _expectCommonPayload(rulePayload, version: 9);
      _expectStableRemoteId(
        mapper.ruleToPayload(rule, categoryRemoteId: _otherRemoteId),
        rulePayload,
      );
      expect(
        rulePayload,
        containsPair('target_type', ReminderTargetType.prayer.value),
      );
      expect(rulePayload, containsPair('target_id', PrayerName.fajr.value));
      expect(
        rulePayload,
        containsPair('title_key', 'reminder.core.fajr.title'),
      );
      expect(
        rulePayload,
        containsPair('description_key', 'reminder.core.fajr.description'),
      );
      expect(
        rulePayload,
        containsPair('delivery_mode', DeliveryMode.gentleBeep.value),
      );
      expect(
        rulePayload,
        containsPair('snooze_policy', SnoozePolicy.fiveMinutes.value),
      );
      expect(
        rulePayload,
        containsPair(
          'schedule_type',
          ReminderScheduleType.beforePrayerStart.value,
        ),
      );
      expect(rulePayload, containsPair('tone', ReminderTone.defaultTone.value));
      expect(rulePayload, containsPair('category_id', _otherRemoteId));
      expect(
        rulePayload,
        containsPair('category_local_id', 'category_remote_or_local'),
      );
      expect(rulePayload, containsPair('category_remote_id', _otherRemoteId));
      _expectNoLocalOnlyFields(rulePayload);
      _expectNoLocalizedUiLeak(rulePayload);
      _expectNoValues(rulePayload, const [
        'Prayer',
        'Gentle beep',
        'Fajr prayer',
      ]);

      _expectCommonPayload(
        categoryPayload,
        remoteId: _otherRemoteId,
        version: 4,
        deletedAt: _deletedAt,
      );
      expect(categoryPayload, containsPair('name', 'user category name'));
      expect(categoryPayload, containsPair('icon_key', 'alarm'));
      expect(categoryPayload, containsPair('color_token', 'reminder'));
      expect(categoryPayload, containsPair('sort_order', 3));
      _expectNoLocalOnlyFields(categoryPayload);
      _expectNoLocalizedUiLeak(categoryPayload);
    });

    test('SettingsSyncMapper maps portable setting payload fields', () {
      final setting = AppSetting(
        key: 'app.theme',
        value: 'iam_dark',
        remoteId: _remoteId,
        userId: _userId,
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        deletedAt: _deletedAt,
        version: 10,
        sourceDeviceId: _deviceId,
      );

      const mapper = SettingsSyncMapper();
      final payload = mapper.toPayload(setting);

      _expectCommonPayload(payload, version: 10, deletedAt: _deletedAt);
      _expectStableRemoteId(mapper.toPayload(setting), payload);
      expect(payload, containsPair('key', 'app.theme'));
      expect(payload, containsPair('value', 'iam_dark'));
      _expectNoLocalOnlyFields(payload);
      _expectNoLocalizedUiLeak(payload);
      _expectNoValues(payload, const ['Dark', 'Theme']);
    });

    test('TrackerSyncMapper maps category and item payloads', () {
      final category = TrackerCategory(
        id: 'local_tracker_category_1',
        remoteId: _remoteId,
        userId: _userId,
        section: TrackerSection.dailyAmal.value,
        name: 'user category name',
        description: 'user description',
        iconKey: 'checklist',
        colorToken: 'amal',
        sortOrder: 2,
        isDefault: false,
        isArchived: false,
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        version: 11,
        sourceDeviceId: _deviceId,
      );
      final item = _trackerItem();

      const mapper = TrackerSyncMapper();
      final categoryPayload = mapper.categoryToPayload(category);
      final itemPayload = mapper.itemToPayload(item);

      _expectCommonPayload(categoryPayload, version: 11);
      _expectStableRemoteId(
        mapper.categoryToPayload(category),
        categoryPayload,
      );
      expect(
        categoryPayload,
        containsPair('section', TrackerSection.dailyAmal.value),
      );
      expect(categoryPayload, containsPair('name', 'user category name'));
      expect(categoryPayload, containsPair('icon_key', 'checklist'));
      expect(categoryPayload, containsPair('color_token', 'amal'));
      expect(categoryPayload, containsPair('sort_order', 2));
      expect(categoryPayload, containsPair('is_archived', false));
      _expectNoLocalOnlyFields(categoryPayload);
      _expectNoLocalizedUiLeak(categoryPayload);
      _expectNoValues(categoryPayload, const ['Daily Amal']);

      _expectCommonPayload(itemPayload, version: 7);
      _expectTrackerItemPayload(itemPayload, item);
      _expectNoLocalOnlyFields(itemPayload);
      _expectNoLocalizedUiLeak(itemPayload);
      _expectNoValues(itemPayload, const ['Daily Amal', 'Boolean']);
    });

    test(
      'TrackerSyncMapper correctly decodes schedule_json into JSON object/array',
      () {
        final mapper = const TrackerSyncMapper();

        // Empty/null cases
        var item = _trackerItem().copyWith(metadataJson: const Value(null));
        expect(mapper.itemToPayload(item)['schedule_json'], equals({}));

        item = _trackerItem().copyWith(metadataJson: const Value(''));
        expect(mapper.itemToPayload(item)['schedule_json'], equals({}));

        item = _trackerItem().copyWith(metadataJson: const Value('   '));
        expect(mapper.itemToPayload(item)['schedule_json'], equals({}));

        // Valid empty json
        item = _trackerItem().copyWith(metadataJson: const Value('{}'));
        expect(mapper.itemToPayload(item)['schedule_json'], equals({}));

        // Valid JSON object
        item = _trackerItem().copyWith(
          metadataJson: const Value('{"days":[1,2]}'),
        );
        expect(
          mapper.itemToPayload(item)['schedule_json'],
          equals({
            "days": [1, 2],
          }),
        );

        // Valid JSON array
        item = _trackerItem().copyWith(metadataJson: const Value('[1,2,3]'));
        expect(mapper.itemToPayload(item)['schedule_json'], equals([1, 2, 3]));

        // Invalid JSON fallback to empty map
        item = _trackerItem().copyWith(metadataJson: const Value('{invalid}'));
        expect(mapper.itemToPayload(item)['schedule_json'], equals({}));

        // Valid JSON literal but not Map/List fallback to empty map
        item = _trackerItem().copyWith(
          metadataJson: const Value('"string_value"'),
        );
        expect(mapper.itemToPayload(item)['schedule_json'], equals({}));
      },
    );

    test('DuaUserStateSyncMapper maps user-specific dua state only', () {
      final state = DuaUserState(
        id: 'local_dua_state_1',
        remoteId: _remoteId,
        userId: _userId,
        duaId: 'dua_entry_1',
        isFavorite: true,
        personalNote: 'personal placeholder note',
        syncStatus: SyncRecordStatuses.pending,
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        version: 12,
        sourceDeviceId: _deviceId,
      );

      const mapper = DuaUserStateSyncMapper();
      final payload = mapper.toPayload(state);

      _expectCommonPayload(payload, version: 12);
      _expectStableRemoteId(mapper.toPayload(state), payload);
      expect(payload, containsPair('dua_id', 'dua_entry_1'));
      expect(payload, containsPair('is_favorite', true));
      expect(
        payload,
        containsPair('personal_note', 'personal placeholder note'),
      );
      expect(payload, isNot(contains('dua_title')));
      expect(payload, isNot(contains('arabic_text')));
      expect(payload, isNot(contains('translation')));
      expect(payload, isNot(contains('transliteration')));
      _expectNoLocalOnlyFields(payload);
      _expectNoLocalizedUiLeak(payload);
    });

    group('relationship ID alignment', () {
      test('Tracker item payload maps remote category ID when provided', () {
        final item = _trackerItem(section: 'daily_amal');
        const mapper = TrackerSyncMapper();
        final payload = mapper.itemToPayload(
          item,
          categoryRemoteId: 'cat-uuid-123',
        );

        expect(payload['category_id'], 'cat-uuid-123');
        expect(payload['category_local_id'], item.categoryId);
        expect(payload['category_remote_id'], 'cat-uuid-123');
      });

      test(
        'Tracker item payload falls back to local category ID when remote category ID is null',
        () {
          final item = _trackerItem(section: 'daily_amal');
          const mapper = TrackerSyncMapper();
          final payload = mapper.itemToPayload(item, categoryRemoteId: null);

          expect(payload['category_id'], item.categoryId);
          expect(payload['category_local_id'], item.categoryId);
          expect(payload['category_remote_id'], isNull);
        },
      );

      test(
        'Daily amal payload contains tracker_item_local_id and tracker_item_remote_id',
        () {
          final log = DailyAmalLog(
            id: 'log-1',
            remoteId: _remoteId,
            userId: _userId,
            trackerItemId: 'local-item-123',
            logDate: _logDate,
            completedValue: 1,
            isCompleted: true,
            createdAt: _createdAt,
            updatedAt: _updatedAt,
            version: 1,
            syncStatus: SyncRecordStatuses.pending,
          );
          const mapper = DailyAmalSyncMapper();
          final payload = mapper.toPayload(
            log,
            trackerItemRemoteId: 'item-uuid-456',
          );

          expect(payload['tracker_item_id'], 'item-uuid-456');
          expect(payload['tracker_item_local_id'], 'local-item-123');
          expect(payload['tracker_item_remote_id'], 'item-uuid-456');
          expect(payload['tracker_item_id'], isNot('local-item-123'));
        },
      );

      test('Daily amal payload rejects missing tracker item remote ID', () {
        final log = DailyAmalLog(
          id: 'log-1',
          remoteId: _remoteId,
          userId: _userId,
          trackerItemId: 'local-item-123',
          logDate: _logDate,
          completedValue: 1,
          isCompleted: true,
          createdAt: _createdAt,
          updatedAt: _updatedAt,
          version: 1,
          syncStatus: SyncRecordStatuses.pending,
        );
        const mapper = DailyAmalSyncMapper();

        expect(() => mapper.toPayload(log), throwsArgumentError);
      });

      test(
        'Dhikr log payload maps remote tracker item ID and keeps local fallback',
        () {
          final log = DhikrLog(
            id: 'log-2',
            remoteId: _remoteId,
            userId: _userId,
            trackerItemId: 'local-item-789',
            logDate: _logDate,
            completedCount: 10,
            sessionCount: 1,
            createdAt: _createdAt,
            updatedAt: _updatedAt,
            version: 1,
            syncStatus: SyncRecordStatuses.pending,
          );
          const mapper = DhikrSyncMapper();
          final payload = mapper.toPayload(
            log,
            trackerItemRemoteId: 'item-uuid-999',
          );

          expect(payload['tracker_item_id'], isNull);
          expect(payload['tracker_item_local_id'], 'local-item-789');
          expect(payload['tracker_item_remote_id'], 'item-uuid-999');
        },
      );

      test(
        'Reading log payload maps remote tracker item ID and keeps local fallback',
        () {
          final log = ReadingLog(
            id: 'log-3',
            remoteId: _remoteId,
            userId: _userId,
            trackerItemId: 'local-item-abc',
            logDate: _logDate,
            readingType: ReadingType.quran.value,
            unit: ReadingUnit.pages.value,
            completedValue: 5,
            createdAt: _createdAt,
            updatedAt: _updatedAt,
            version: 1,
            syncStatus: SyncRecordStatuses.pending,
          );
          const mapper = ReadingSyncMapper();
          final payload = mapper.toPayload(
            log,
            trackerItemRemoteId: 'item-uuid-888',
          );

          expect(payload['tracker_item_id'], 'item-uuid-888');
          expect(payload['tracker_item_local_id'], 'local-item-abc');
          expect(payload['tracker_item_remote_id'], 'item-uuid-888');
        },
      );

      test(
        'Reflection log payload maps remote tracker item ID and keeps local fallback',
        () {
          final log = GunahLog(
            id: 'log-4',
            remoteId: _remoteId,
            userId: _userId,
            trackerItemId: 'local-item-xyz',
            logDate: _logDate,
            status: 'repented',
            isPrivate: true,
            createdAt: _createdAt,
            updatedAt: _updatedAt,
            version: 1,
            syncStatus: SyncRecordStatuses.pending,
            reflectionType: 'daily_reflection',
          );
          const mapper = ReflectionSyncMapper();
          final payload = mapper.toPayload(
            log,
            trackerItemRemoteId: 'item-uuid-777',
          );
          final metadata = payload['metadata_json'] as Map<String, dynamic>;

          expect(payload['local_date'], '2026-05-16');
          expect(payload['content'], 'repented');
          expect(metadata['tracker_item_local_id'], 'local-item-xyz');
          expect(metadata['tracker_item_remote_id'], 'item-uuid-777');
        },
      );

      test(
        'Reminder rule payload maps category local and remote IDs when resolved',
        () {
          final rule = ReminderRule(
            id: 'rule-1',
            remoteId: _remoteId,
            userId: _userId,
            targetType: 'prayer',
            targetId: 'fajr',
            title: 'fajr alert',
            isCore: true,
            canDisable: true,
            deliveryMode: DeliveryMode.gentleBeep.value,
            snoozePolicy: SnoozePolicy.fiveMinutes.value,
            vibrationEnabled: true,
            requireDhikrMission: false,
            scheduleType: ReminderScheduleType.beforePrayerStart.value,
            tone: ReminderTone.defaultTone.value,
            isEnabled: true,
            categoryId: 'local-cat-999',
            createdAt: _createdAt,
            updatedAt: _updatedAt,
            version: 1,
            syncStatus: SyncRecordStatuses.pending,
          );
          const mapper = ReminderSyncMapper();
          final payload = mapper.ruleToPayload(
            rule,
            categoryRemoteId: 'cat-uuid-555',
          );

          expect(payload['category_id'], 'cat-uuid-555');
          expect(payload['category_local_id'], 'local-cat-999');
          expect(payload['category_remote_id'], 'cat-uuid-555');
        },
      );
    });

    test(
      'ReminderSyncMapper rejects category relationship without remote ID',
      () {
        final rule = ReminderRule(
          id: 'local_reminder_rule_1',
          remoteId: _remoteId,
          userId: _userId,
          targetType: ReminderTargetType.custom.value,
          targetId: 'custom_reminder',
          title: 'user reminder title',
          isCore: false,
          canDisable: true,
          deliveryMode: DeliveryMode.gentleBeep.value,
          snoozePolicy: SnoozePolicy.disabled.value,
          vibrationEnabled: true,
          requireDhikrMission: false,
          scheduleType: ReminderScheduleType.fixedTime.value,
          tone: ReminderTone.defaultTone.value,
          isEnabled: true,
          categoryId: 'local_category_id',
          syncStatus: SyncRecordStatuses.pending,
          createdAt: _createdAt,
          updatedAt: _updatedAt,
          version: 1,
        );

        const mapper = ReminderSyncMapper();

        expect(() => mapper.ruleToPayload(rule), throwsArgumentError);
      },
    );

    test('PrayerSyncMapper payloadToCompanion sets id to remote_id', () {
      final payload = {
        'id': 'remote-uuid-1',
        'remote_id': 'remote-uuid-1',
        'user_id': 'user-1',
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'version': 2,
        'source_device_id': 'device-1',
        'local_date': syncDateOnly(DateTime.now().toUtc()),
        'prayer_key': 'fajr',
        'fard_rakat': 2,
        'fard_status': 'prayed',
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
      };

      const mapper = PrayerSyncMapper();
      final companion = mapper.payloadToCompanion(payload);

      expect(companion.id.value, 'remote-uuid-1');
      expect(companion.remoteId.value, 'remote-uuid-1');
      expect(companion.userId.value, 'user-1');
    });

    test('KazaSyncMapper payloadToCompanion sets id to remote_id', () {
      final trackerPayload = {
        'id': 'remote-uuid-tracker',
        'remote_id': 'remote-uuid-tracker',
        'user_id': 'user-1',
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'version': 3,
        'source_device_id': 'device-1',
        'prayer_name': 'asr',
        'pending_count': 10,
        'completed_count': 3,
        'daily_target': 1,
      };

      final logPayload = {
        'id': 'remote-uuid-log',
        'remote_id': 'remote-uuid-log',
        'user_id': 'user-1',
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'version': 1,
        'source_device_id': 'device-1',
        'prayer_name': 'asr',
        'log_date': syncDateOnly(DateTime.now().toUtc()),
        'count': 1,
      };

      const mapper = KazaSyncMapper();
      final trackerCompanion = mapper.trackerPayloadToCompanion(trackerPayload);
      final logCompanion = mapper.logPayloadToCompanion(logPayload);

      expect(trackerCompanion.id.value, 'remote-uuid-tracker');
      expect(trackerCompanion.remoteId.value, 'remote-uuid-tracker');
      expect(logCompanion.id.value, 'remote-uuid-log');
      expect(logCompanion.remoteId.value, 'remote-uuid-log');
    });
  });
}

TrackerItem _trackerItem({
  String section = 'daily_amal',
  String trackerType = 'boolean',
  String? unit,
}) {
  return TrackerItem(
    id: 'local_tracker_item_1',
    remoteId: _remoteId,
    userId: _userId,
    section: section,
    categoryId: 'local_category_1',
    title: 'user item title',
    description: 'user item description',
    trackerType: trackerType,
    targetValue: 1,
    unit: unit,
    iconKey: 'checklist',
    colorToken: 'amal',
    sortOrder: 4,
    isDefault: false,
    isFavorite: true,
    isArchived: false,
    reminderEnabled: true,
    routineSlot: RoutineSlot.afterFajr.value,
    metadataJson: '{"source":"test"}',
    syncStatus: SyncRecordStatuses.pending,
    createdAt: _createdAt,
    updatedAt: _updatedAt,
    version: 7,
    sourceDeviceId: _deviceId,
  );
}

void _expectCommonPayload(
  Map<String, dynamic> payload, {
  String remoteId = _remoteId,
  int version = 1,
  DateTime? deletedAt,
}) {
  expect(payload, containsPair('remote_id', remoteId));
  expect(payload, containsPair('created_at', _createdAt.toIso8601String()));
  expect(payload, containsPair('updated_at', _updatedAt.toIso8601String()));
  expect(payload, containsPair('deleted_at', deletedAt?.toIso8601String()));
  expect(payload, containsPair('version', version));
  expect(DateTime.parse(payload['created_at'] as String), _createdAt);
  expect(DateTime.parse(payload['updated_at'] as String), _updatedAt);
  final deletedAtValue = payload['deleted_at'];
  if (deletedAtValue != null) {
    expect(DateTime.parse(deletedAtValue as String), deletedAt);
  }

  for (final dateKey in [
    'local_date',
    'log_date',
    'start_date',
    'prayer_date',
  ]) {
    if (payload.containsKey(dateKey)) {
      final value = payload[dateKey];
      if (value != null) {
        expect(
          (value as String).contains('T'),
          isFalse,
          reason: '$dateKey must not contain time component "T"',
        );
      }
    }
  }
}

void _expectStableRemoteId(
  Map<String, dynamic> repeatedPayload,
  Map<String, dynamic> originalPayload,
) {
  expect(repeatedPayload['remote_id'], originalPayload['remote_id']);
}

void _expectTrackerItemPayload(Map<String, dynamic> payload, TrackerItem item) {
  expect(payload, containsPair('section', item.section));
  expect(payload, containsPair('category_id', item.categoryId));
  expect(payload, containsPair('title', item.title));
  expect(payload, containsPair('description', item.description));
  expect(payload, containsPair('tracker_type', item.trackerType));
  expect(payload, containsPair('target_value', item.targetValue));
  expect(payload, containsPair('unit', item.unit));
  expect(payload, containsPair('icon_key', item.iconKey));
  expect(payload, containsPair('color_token', item.colorToken));
  expect(payload, containsPair('sort_order', item.sortOrder));
  expect(payload, containsPair('is_default', item.isDefault));
  expect(payload, containsPair('is_favorite', item.isFavorite));
  expect(payload, containsPair('is_archived', item.isArchived));
  expect(payload, containsPair('reminder_enabled', item.reminderEnabled));
  expect(payload, containsPair('routine_slot', RoutineSlot.afterFajr.value));

  if (payload.containsKey('schedule_json')) {
    final metadata = item.metadataJson;
    if (metadata != null && metadata.trim().isNotEmpty) {
      final decoded = jsonDecode(metadata);
      if (item.section == TrackerSection.dhikr.value ||
          item.section == TrackerSection.reading.value) {
        final Map<String, dynamic> metadataMap = decoded is Map
            ? Map<String, dynamic>.from(decoded)
            : {};
        expect(
          payload,
          containsPair(
            'schedule_json',
            metadataMap['schedule_json'] ?? <String, dynamic>{},
          ),
        );
      } else {
        expect(payload, containsPair('schedule_json', decoded));
      }
    } else {
      expect(payload, containsPair('schedule_json', {}));
    }
  } else {
    expect(payload, containsPair('metadata_json', item.metadataJson));
  }
}

void _expectNoLocalOnlyFields(Map<String, dynamic> payload) {
  expect(payload, isNot(contains('id')));
  expect(payload, isNot(contains('sync_status')));
  expect(payload, isNot(contains('last_synced_at')));
  expect(payload, isNot(contains('user_id')));
  expect(payload, isNot(contains('source_device_id')));
}

void _expectNoCacheSnapshotFields(Map<String, dynamic> payload) {
  for (final key in payload.keys) {
    expect(key, isNot(contains('snapshot')));
  }
}

void _expectNoLocalizedUiLeak(Map<String, dynamic> payload) {
  for (final key in payload.keys) {
    expect(key, isNot(contains('display')));
    expect(key, isNot(contains('localized')));
    expect(key, isNot(contains('label')));
    expect(key, isNot(contains('l10n')));
  }
}

void _expectNoValues(Map<String, dynamic> payload, List<String> forbidden) {
  for (final value in payload.values.whereType<String>()) {
    for (final forbiddenValue in forbidden) {
      expect(value, isNot(forbiddenValue));
    }
  }
}
