part of 'reminder_repository.dart';

extension ReminderRepositoryCoreRepairExtension on ReminderRepository {
  Future<bool> ensureCoreReminderRules(
    List<ReminderCoreDefinition> coreDefinitions,
  ) async {
    final syncIdentity = await _syncIdentity(
      intent: SyncWriteIntent.systemGenerated,
    );
    final now = DateTime.now().toUtc();
    var changed = false;

    await _syncTransaction.runSyncWrite(() async {
      for (final definition in coreDefinitions) {
        final existingById = await (_database.select(
          _database.reminderRules,
        )..where((rule) => rule.id.equals(definition.id))).getSingleOrNull();

        final existingByTarget =
            await (_database.select(_database.reminderRules)..where(
                  (rule) =>
                      rule.targetType.equals(definition.targetType) &
                      rule.targetId.equals(definition.targetId) &
                      rule.id.equals(definition.id).not(),
                ))
                .getSingleOrNull();

        if (existingById == null && existingByTarget == null) {
          await _database
              .into(_database.reminderRules)
              .insert(
                ReminderRulesCompanion.insert(
                  id: definition.id,
                  userId: Value(syncIdentity.userId),
                  targetType: definition.targetType,
                  targetId: definition.targetId,
                  title: definition.title,
                  titleKey: Value(definition.titleKey),
                  scheduleType: Value(definition.scheduleType),
                  hour: Value(definition.hour),
                  minute: Value(definition.minute),
                  fixedTimeMinutes: Value(definition.fixedTimeMinutes),
                  prayerName: Value(definition.prayerName),
                  offsetMinutes: Value(definition.offsetMinutes),
                  anchorPrayer: Value(definition.prayerName),
                  anchorOffset: Value(definition.offsetMinutes),
                  isCore: const Value(true),
                  canDisable: const Value(false),
                  isEnabled: const Value(true),
                  deliveryMode: Value(definition.deliveryMode),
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
            final inserted = (await _getReminderRule(definition.id))!;
            await _enqueueReminderRuleUpsert(inserted, baseVersion: 0);
          }
          changed = true;
          continue;
        }

        var existing = existingById ?? existingByTarget!;
        var resolvedCreatedAt = existing.createdAt;

        if (existingByTarget != null && existingById == null) {
          final migrated = existingByTarget.copyWith(
            id: definition.id,
            userId: Value(existingByTarget.userId ?? syncIdentity.userId),
            syncStatus: syncIdentity.shouldEnqueueSync
                ? SyncRecordStatuses.pending
                : SyncRecordStatuses.localOnly,
            updatedAt: now,
            version: existingByTarget.version + 1,
            sourceDeviceId: Value(syncIdentity.deviceId),
          );
          await _database
              .into(_database.reminderRules)
              .insertOnConflictUpdate(migrated);
          if (syncIdentity.shouldEnqueueSync) {
            await _enqueueReminderRuleUpsert(
              migrated,
              baseVersion: _baseVersionForLocalReminderRule(existingByTarget),
            );
          }
          existing = migrated;
          resolvedCreatedAt = existingByTarget.createdAt;
          changed = true;
        } else if (existingByTarget != null) {
          final migratedTargetId = await _safeMigratedReminderTargetId(
            existingByTarget.targetType,
            existingByTarget.targetId,
          );
          final migrated = existingByTarget.copyWith(
            targetId: migratedTargetId,
            isCore: false,
            canDisable: true,
            userId: Value(existingByTarget.userId ?? syncIdentity.userId),
            syncStatus: syncIdentity.shouldEnqueueSync
                ? SyncRecordStatuses.pending
                : SyncRecordStatuses.localOnly,
            updatedAt: now,
            version: existingByTarget.version + 1,
            sourceDeviceId: Value(syncIdentity.deviceId),
          );
          await _database
              .into(_database.reminderRules)
              .insertOnConflictUpdate(migrated);
          if (syncIdentity.shouldEnqueueSync) {
            await _enqueueReminderRuleUpsert(
              migrated,
              baseVersion: _baseVersionForLocalReminderRule(existingByTarget),
            );
          }
          changed = true;
        }

        final finalSchedule =
            _isValidReminderScheduleType(existing.scheduleType)
            ? existing.scheduleType
            : definition.scheduleType;

        int? finalHour;
        int? finalMinute;
        int? finalFixedTimeMinutes;
        String? finalPrayerName;
        int? finalOffsetMinutes;

        if (finalSchedule == ReminderScheduleType.fixedTime.value ||
            finalSchedule == 'fixed_time') {
          finalHour = existing.hour ?? definition.hour;
          finalMinute = existing.minute ?? definition.minute;
          if (finalHour == null || finalMinute == null) {
            if (existing.fixedTimeMinutes != null) {
              finalHour = existing.fixedTimeMinutes! ~/ 60;
              finalMinute = existing.fixedTimeMinutes! % 60;
            } else if (definition.fixedTimeMinutes != null) {
              finalHour = definition.fixedTimeMinutes! ~/ 60;
              finalMinute = definition.fixedTimeMinutes! % 60;
            }
          }
          finalHour ??= 9;
          finalMinute ??= 0;
          finalFixedTimeMinutes = finalHour * 60 + finalMinute;
        } else {
          finalPrayerName =
              existing.prayerName ??
              existing.anchorPrayer ??
              definition.prayerName;
          finalOffsetMinutes =
              existing.offsetMinutes ??
              existing.anchorOffset ??
              definition.offsetMinutes;
        }

        final finalDeliveryMode = existing.deliveryMode.isNotEmpty
            ? existing.deliveryMode
            : definition.deliveryMode;

        final needsRepair =
            existing.id != definition.id ||
            existing.targetType != definition.targetType ||
            existing.targetId != definition.targetId ||
            existing.titleKey != definition.titleKey ||
            !existing.isCore ||
            existing.canDisable ||
            !existing.isEnabled ||
            existing.deletedAt != null ||
            existing.scheduleType != finalSchedule ||
            existing.hour != finalHour ||
            existing.minute != finalMinute ||
            existing.fixedTimeMinutes != finalFixedTimeMinutes ||
            (finalSchedule != ReminderScheduleType.fixedTime.value &&
                finalSchedule != 'fixed_time' &&
                (existing.prayerName != finalPrayerName ||
                    existing.offsetMinutes != finalOffsetMinutes)) ||
            existing.deliveryMode != finalDeliveryMode;

        if (!needsRepair) continue;

        await _database
            .into(_database.reminderRules)
            .insertOnConflictUpdate(
              ReminderRulesCompanion(
                id: Value(definition.id),
                remoteId: Value(existing.remoteId),
                userId: Value(existing.userId ?? syncIdentity.userId),
                targetType: Value(definition.targetType),
                targetId: Value(definition.targetId),
                title: Value(definition.title),
                titleKey: Value(definition.titleKey),
                descriptionKey: Value(existing.descriptionKey),
                isCore: const Value(true),
                canDisable: const Value(false),
                isEnabled: const Value(true),
                deletedAt: const Value(null),
                scheduleType: Value(finalSchedule),
                hour: Value(finalHour),
                minute: Value(finalMinute),
                fixedTimeMinutes: Value(finalFixedTimeMinutes),
                repeatDays: Value(existing.repeatDays),
                daysOfWeek: Value(existing.daysOfWeek),
                prayerName: Value(finalPrayerName),
                offsetMinutes: Value(finalOffsetMinutes),
                anchorPrayer: Value(finalPrayerName),
                anchorOffset: Value(finalOffsetMinutes),
                deliveryMode: Value(finalDeliveryMode),
                tone: Value(existing.tone),
                snoozePolicy: Value(existing.snoozePolicy),
                vibrationEnabled: Value(existing.vibrationEnabled),
                soundKey: Value(existing.soundKey),
                syncStatus: Value(
                  syncIdentity.shouldEnqueueSync
                      ? SyncRecordStatuses.pending
                      : SyncRecordStatuses.localOnly,
                ),
                note: Value(existing.note),
                categoryId: Value(existing.categoryId),
                createdAt: Value(resolvedCreatedAt),
                updatedAt: Value(now),
                version: Value(existing.version + 1),
                sourceDeviceId: Value(syncIdentity.deviceId),
              ),
            );
        final repaired = (await _getReminderRule(definition.id))!;
        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueReminderRuleUpsert(
            repaired,
            baseVersion: _baseVersionForLocalReminderRule(existing),
          );
        }
        changed = true;
      }
    });

    return changed;
  }

  Future<String> _safeMigratedReminderTargetId(
    String targetType,
    String targetId,
  ) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < 100; i++) {
      final candidate = '${targetId}_migrated_$timestamp${i == 0 ? '' : '_$i'}';
      final existing =
          await (_database.select(_database.reminderRules)..where(
                (rule) =>
                    rule.targetType.equals(targetType) &
                    rule.targetId.equals(candidate),
              ))
              .getSingleOrNull();
      if (existing == null) return candidate;
    }
    return '${targetId}_migrated_${DateTime.now().microsecondsSinceEpoch}';
  }
}

bool _isValidReminderScheduleType(String? type) {
  if (type == null || type.isEmpty) return false;
  return ReminderScheduleType.values.any(
        (schedule) => schedule.value == type,
      ) ||
      type == 'fixed_time' ||
      type == 'before_prayer' ||
      type == 'after_prayer' ||
      type == 'before_prayer_start' ||
      type == 'after_prayer_start' ||
      type == 'before_prayer_end' ||
      type == 'before_jamaah' ||
      type == 'after_jamaah';
}
