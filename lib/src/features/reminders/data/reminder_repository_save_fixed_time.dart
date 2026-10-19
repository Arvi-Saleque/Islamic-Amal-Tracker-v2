part of 'reminder_repository.dart';

extension ReminderRepositorySaveFixedTimeExtension on ReminderRepository {
  Future<ReminderRule> saveFixedTimeReminder({
    required ReminderTargetType targetType,
    required String targetId,
    required String title,
    required int hour,
    required int minute,
    List<int> daysOfWeek = const [],
    ReminderTone tone = ReminderTone.defaultTone,
    String? note,
    String? categoryId,
    DeliveryMode? deliveryMode,
    SnoozePolicy? snoozePolicy,
    bool? vibrationEnabled,
    String? titleKey,
    String? descriptionKey,
    String? missionType,
    int? missionTarget,
    String? missionDhikrText,
  }) async {
    _validateFixedTime(hour: hour, minute: minute, daysOfWeek: daysOfWeek);

    final syncIdentity = await _syncIdentity();
    final now = DateTime.now().toUtc();
    final existingRules = await getRulesForTarget(
      targetType: targetType,
      targetId: targetId,
    );
    final existing = existingRules.isEmpty
        ? null
        : _selectReminderRuleKeeper(existingRules);
    final daysValue = _encodeDaysOfWeek(daysOfWeek);

    return _syncTransaction.runSyncWrite(() async {
      await _requireActiveTrackerItemReminderTarget(
        database: _database,
        targetType: targetType,
        targetId: targetId,
      );

      if (existing == null) {
        final id = _idGenerator.newId();

        await _database
            .into(_database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: id,
                userId: Value(syncIdentity.userId),
                targetType: targetType.value,
                targetId: targetId,
                title: title.trim(),
                titleKey: Value(titleKey),
                descriptionKey: Value(descriptionKey),
                hour: Value(hour),
                minute: Value(minute),
                daysOfWeek: Value(daysValue),
                fixedTimeMinutes: Value(hour * 60 + minute),
                repeatDays: Value(daysValue),
                scheduleType: Value(ReminderScheduleType.fixedTime.value),
                tone: Value(tone.value),
                note: Value(note),
                categoryId: Value(categoryId),
                deliveryMode: deliveryMode != null
                    ? Value(deliveryMode.value)
                    : const Value.absent(),
                snoozePolicy: snoozePolicy != null
                    ? Value(snoozePolicy.value)
                    : const Value.absent(),
                vibrationEnabled: vibrationEnabled != null
                    ? Value(vibrationEnabled)
                    : const Value.absent(),
                missionType: Value(missionType),
                missionTarget: Value(missionTarget),
                missionDhikrText: Value(missionDhikrText),
                syncStatus: Value(
                  syncIdentity.shouldEnqueueSync
                      ? SyncRecordStatuses.pending
                      : SyncRecordStatuses.localOnly,
                ),
                createdAt: Value(now),
                updatedAt: Value(now),
                version: const Value(1),
                sourceDeviceId: Value(syncIdentity.deviceId),
              ),
            );
        if (syncIdentity.shouldEnqueueSync) {
          final inserted = (await _getReminderRule(id))!;
          await _enqueueReminderRuleUpsert(inserted, baseVersion: 0);
        }
        await _setTrackerItemReminderFlag(
          _trackerRepository,
          targetType,
          targetId,
          true,
        );

        return (await getRuleForTarget(
          targetType: targetType,
          targetId: targetId,
        ))!;
      }

      await _softDeleteDuplicateReminderRules(
        keepRuleId: existing.id,
        duplicateRules: existingRules,
        now: now,
        deviceId: syncIdentity.deviceId,
        syncIdentity: syncIdentity,
      );

      await (_database.update(
        _database.reminderRules,
      )..where((rule) => rule.id.equals(existing.id))).write(
        ReminderRulesCompanion(
          userId: Value(existing.userId ?? syncIdentity.userId),
          title: Value(title.trim()),
          titleKey: Value(titleKey),
          descriptionKey: Value(descriptionKey),
          scheduleType: Value(ReminderScheduleType.fixedTime.value),
          hour: Value(hour),
          minute: Value(minute),
          daysOfWeek: Value(daysValue),
          fixedTimeMinutes: Value(hour * 60 + minute),
          repeatDays: Value(daysValue),
          tone: Value(tone.value),
          note: Value(note),
          categoryId: Value(categoryId),
          isEnabled: const Value(true),
          deliveryMode: deliveryMode != null
              ? Value(deliveryMode.value)
              : const Value.absent(),
          snoozePolicy: snoozePolicy != null
              ? Value(snoozePolicy.value)
              : const Value.absent(),
          vibrationEnabled: vibrationEnabled != null
              ? Value(vibrationEnabled)
              : const Value.absent(),
          missionType: Value(missionType),
          missionTarget: Value(missionTarget),
          missionDhikrText: Value(missionDhikrText),
          syncStatus: Value(
            syncIdentity.shouldEnqueueSync
                ? SyncRecordStatuses.pending
                : SyncRecordStatuses.localOnly,
          ),
          updatedAt: Value(now),
          deletedAt: const Value(null),
          version: Value(existing.version + 1),
          sourceDeviceId: Value(syncIdentity.deviceId),
        ),
      );
      final updated = (await _getReminderRule(existing.id))!;
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueReminderRuleUpsert(
          updated,
          baseVersion: _baseVersionForLocalReminderRule(existing),
        );
      }
      await _setTrackerItemReminderFlag(
        _trackerRepository,
        targetType,
        targetId,
        true,
      );

      return (await getRuleForTarget(
        targetType: targetType,
        targetId: targetId,
      ))!;
    });
  }
}

extension ReminderRepositoryUpdateFixedTimeExtension on ReminderRepository {
  /// Moves an existing fixed-time reminder to [hour]:[minute] and keeps every
  /// other setting (tone, delivery mode, snooze, vibration, mission, days,
  /// title and description keys). Returns the stored rule, or `null` when
  /// there is no live rule with [ruleId].
  ///
  /// Use this for "change only the time" flows (smart suggestions): calling
  /// [ReminderRepositorySaveFixedTimeExtension.saveFixedTimeReminder] with a
  /// partial set of arguments resets the fields it is not given.
  Future<ReminderRule?> updateFixedTimeReminderTime({
    required String ruleId,
    required int hour,
    required int minute,
  }) async {
    _validateFixedTime(hour: hour, minute: minute, daysOfWeek: const []);

    final syncIdentity = await _syncIdentity();
    final now = DateTime.now().toUtc();
    final rule = await _getReminderRule(ruleId);
    if (rule == null || rule.deletedAt != null) return null;

    final updated = rule.copyWith(
      hour: Value(hour),
      minute: Value(minute),
      fixedTimeMinutes: Value(hour * 60 + minute),
      userId: Value(rule.userId ?? syncIdentity.userId),
      syncStatus: syncIdentity.shouldEnqueueSync
          ? SyncRecordStatuses.pending
          : SyncRecordStatuses.localOnly,
      updatedAt: now,
      version: rule.version + 1,
      sourceDeviceId: Value(syncIdentity.deviceId),
    );
    await _syncTransaction.runSyncWrite(() async {
      await _database
          .into(_database.reminderRules)
          .insertOnConflictUpdate(updated);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueReminderRuleUpsert(
          updated,
          baseVersion: _baseVersionForLocalReminderRule(rule),
        );
      }
    });
    return updated;
  }
}

String? _encodeDaysOfWeek(List<int> daysOfWeek) {
  final uniqueDays =
      daysOfWeek
          .where((day) => day >= DateTime.monday && day <= DateTime.sunday)
          .toSet()
          .toList()
        ..sort();

  if (uniqueDays.isEmpty) {
    return null;
  }

  return uniqueDays.join(',');
}

void _validateFixedTime({
  required int hour,
  required int minute,
  required List<int> daysOfWeek,
}) {
  if (hour < 0 || hour > 23) {
    throw ArgumentError.value(hour, 'hour', 'Must be between 0 and 23.');
  }
  if (minute < 0 || minute > 59) {
    throw ArgumentError.value(minute, 'minute', 'Must be between 0 and 59.');
  }
  for (final day in daysOfWeek) {
    if (day < DateTime.monday || day > DateTime.sunday) {
      throw ArgumentError.value(
        daysOfWeek,
        'daysOfWeek',
        'Weekdays must use DateTime weekday values from 1 to 7.',
      );
    }
  }
}
