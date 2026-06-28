part of 'reminder_repository.dart';

extension ReminderRepositorySavePrayerRelativeExtension on ReminderRepository {
  Future<ReminderRule> savePrayerRelativeReminder({
    required ReminderTargetType targetType,
    required String targetId,
    required String title,
    required ReminderScheduleType scheduleType,
    required String anchorPrayer,
    required int anchorOffset,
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
    final syncIdentity = await _syncIdentity();
    final now = DateTime.now().toUtc();
    final existingRules = await getRulesForTarget(
      targetType: targetType,
      targetId: targetId,
    );
    final existing = existingRules.isEmpty
        ? null
        : _selectReminderRuleKeeper(existingRules);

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
                scheduleType: Value(scheduleType.value),
                anchorPrayer: Value(anchorPrayer),
                anchorOffset: Value(anchorOffset),
                prayerName: Value(anchorPrayer),
                offsetMinutes: Value(anchorOffset),
                tone: Value(tone.value),
                note: Value(note),
                categoryId: Value(categoryId),
                deliveryMode: deliveryMode != null
                    ? Value(deliveryMode.value)
                    : Value(DeliveryMode.gentleBeep.value),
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
      } else {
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
            scheduleType: Value(scheduleType.value),
            hour: const Value(null),
            minute: const Value(null),
            daysOfWeek: const Value(null),
            fixedTimeMinutes: const Value(null),
            repeatDays: const Value(null),
            anchorPrayer: Value(anchorPrayer),
            anchorOffset: Value(anchorOffset),
            prayerName: Value(anchorPrayer),
            offsetMinutes: Value(anchorOffset),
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
      }

      return (await getRuleForTarget(
        targetType: targetType,
        targetId: targetId,
      ))!;
    });
  }
}
