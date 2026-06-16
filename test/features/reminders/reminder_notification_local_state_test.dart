import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_occurrence_metadata.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';

void main() {
  test(
    'notification migration flags use sync metadata, not app settings',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final service = ReminderNotificationService(database: database);

      expect(await service.needsBeepChannelMigrationV5(), isTrue);
      expect(await service.needsDefaultSoundChannelMigrationV6(), isTrue);

      await service.markBeepChannelMigrationV5Done();
      await service.markDefaultSoundChannelMigrationV6Done();

      expect(await service.needsBeepChannelMigrationV5(), isFalse);
      expect(await service.needsDefaultSoundChannelMigrationV6(), isFalse);
      expect(await database.select(database.appSettings).get(), isEmpty);
      expect(
        await SyncMetadataDao(
          database,
        ).getValue('reminder_beep_channel_migration_v5_done'),
        'true',
      );
      expect(
        await SyncMetadataDao(
          database,
        ).getValue('reminder_default_sound_channel_migration_v6_done'),
        'true',
      );
    },
  );

  test('native fired queue records an occurrence once when repeated', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final service = ReminderNotificationService(database: database);
    final rule = _rule(id: 'morning');
    final triggerAt = DateTime(2026, 6, 1, 8);
    final firedAt = triggerAt.add(const Duration(seconds: 2));
    await database.into(database.reminderRules).insert(rule.toCompanion(true));
    final event = _nativeEvent(
      rule: rule,
      triggerAt: triggerAt,
      action: 'FIRED',
      eventAt: firedAt,
    );

    await service.processPendingNativeEvents('$event;$event');

    final events = await database.select(database.smartReminderEvents).get();
    expect(events, hasLength(1));
    expect(events.single.id, reminderOccurrenceId(rule.id, triggerAt));
    expect(events.single.firedAt, firedAt);
  });

  test('native dismiss queue updates the matching occurrence', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final service = ReminderNotificationService(database: database);
    final rule = _rule(id: 'evening');
    final triggerAt = DateTime(2026, 6, 1, 18);
    final dismissedAt = triggerAt.add(const Duration(minutes: 1));
    await database.into(database.reminderRules).insert(rule.toCompanion(true));

    await service.processPendingNativeEvents(
      _nativeEvent(
        rule: rule,
        triggerAt: triggerAt,
        action: 'DISMISS',
        eventAt: dismissedAt,
      ),
    );

    final event = await database
        .select(database.smartReminderEvents)
        .getSingle();
    expect(event.dismissedAt, dismissedAt);
    expect(event.actionTaken, SmartReminderActionTaken.dismissed.value);
  });

  test('native snooze queue updates the matching occurrence', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final service = ReminderNotificationService(database: database);
    final rule = _rule(id: 'reading');
    final triggerAt = DateTime(2026, 6, 1, 20);
    final snoozedAt = triggerAt.add(const Duration(minutes: 1));
    await database.into(database.reminderRules).insert(rule.toCompanion(true));

    await service.processPendingNativeEvents(
      _nativeEvent(
        rule: rule,
        triggerAt: triggerAt,
        action: 'SNOOZE',
        eventAt: snoozedAt,
      ),
    );

    final event = await database
        .select(database.smartReminderEvents)
        .getSingle();
    expect(event.snoozedAt, snoozedAt);
    expect(event.actionTaken, SmartReminderActionTaken.snoozed.value);
  });
}

ReminderRule _rule({required String id}) {
  final now = DateTime(2026, 6, 1);
  return ReminderRule(
    id: id,
    remoteId: 'remote_$id',
    targetType: ReminderTargetType.custom.value,
    targetId: 'target_$id',
    title: id,
    isCore: false,
    canDisable: true,
    deliveryMode: DeliveryMode.gentleBeep.value,
    snoozePolicy: SnoozePolicy.disabled.value,
    vibrationEnabled: true,
    requireDhikrMission: false,
    scheduleType: ReminderScheduleType.fixedTime.value,
    hour: 8,
    minute: 0,
    tone: ReminderTone.defaultTone.value,
    isEnabled: true,
    syncStatus: SyncStatus.synced.value,
    createdAt: now,
    updatedAt: now,
    version: 1,
  );
}

String _nativeEvent({
  required ReminderRule rule,
  required DateTime triggerAt,
  required String action,
  required DateTime eventAt,
}) {
  return jsonEncode({
    'ruleId': rule.id,
    'baseRuleId': rule.id,
    'action': action,
    'executedByNative': true,
    'timestampMillis': eventAt.millisecondsSinceEpoch,
    'payload': ReminderOccurrenceMetadata.forRule(
      rule: rule,
      triggerAt: triggerAt,
    ).encodePayload(),
  });
}
