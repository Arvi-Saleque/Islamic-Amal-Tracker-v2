part of 'reminder_repository.dart';

/// Metadata key that marks the one-time move of the old core reminder
/// defaults (Dhuhr 14:00, Maghrib +10) to the new ones (Dhuhr 13:00,
/// Maghrib +5).
const coreReminderDefaultsV2MigrationKey =
    'reminders.core_defaults_v2_migrated';

/// Old and new defaults for the core reminders whose defaults changed.
const legacyCoreDhuhrFixedTimeMinutes = 14 * 60;
const coreDhuhrFixedTimeMinutes = 13 * 60;
const legacyCoreMaghribOffsetMinutes = 10;
const coreMaghribOffsetMinutes = 5;

extension ReminderRepositoryCoreDefaultsExtension on ReminderRepository {
  /// Moves core reminders that still carry an old default to the new default.
  ///
  /// Runs once per install (guarded by [coreReminderDefaultsV2MigrationKey]),
  /// so a user who later picks 14:00 or +10 on purpose keeps it. Only exact
  /// old defaults are touched; any other time or offset is left alone.
  ///
  /// Returns the rules as they were before the change, so the caller can
  /// cancel their already scheduled notifications.
  Future<List<ReminderRule>> migrateLegacyCoreReminderDefaults() async {
    final metadata = SyncMetadataDao(_database);
    if (await metadata.getValue(coreReminderDefaultsV2MigrationKey) ==
        'true') {
      return const [];
    }

    final syncIdentity = await _syncIdentity(
      intent: SyncWriteIntent.systemGenerated,
    );
    final now = DateTime.now().toUtc();
    final previous = <ReminderRule>[];

    await _syncTransaction.runSyncWrite(() async {
      final dhuhr = await _getReminderRule('core_prayer_dhuhr');
      if (dhuhr != null &&
          dhuhr.deletedAt == null &&
          dhuhr.scheduleType == ReminderScheduleType.fixedTime.value &&
          _fixedMinutesOf(dhuhr) == legacyCoreDhuhrFixedTimeMinutes) {
        final updated = dhuhr.copyWith(
          hour: const Value(coreDhuhrFixedTimeMinutes ~/ 60),
          minute: const Value(coreDhuhrFixedTimeMinutes % 60),
          fixedTimeMinutes: const Value(coreDhuhrFixedTimeMinutes),
          userId: Value(dhuhr.userId ?? syncIdentity.userId),
          syncStatus: syncIdentity.shouldEnqueueSync
              ? SyncRecordStatuses.pending
              : SyncRecordStatuses.localOnly,
          updatedAt: now,
          version: dhuhr.version + 1,
          sourceDeviceId: Value(syncIdentity.deviceId),
        );
        await _writeMigratedCoreRule(dhuhr, updated, syncIdentity);
        previous.add(dhuhr);
      }

      final maghrib = await _getReminderRule('core_prayer_maghrib');
      if (maghrib != null &&
          maghrib.deletedAt == null &&
          maghrib.scheduleType == 'after_prayer_start' &&
          (maghrib.prayerName ?? maghrib.anchorPrayer) == 'maghrib' &&
          (maghrib.offsetMinutes ?? maghrib.anchorOffset) ==
              legacyCoreMaghribOffsetMinutes) {
        final updated = maghrib.copyWith(
          offsetMinutes: const Value(coreMaghribOffsetMinutes),
          anchorOffset: const Value(coreMaghribOffsetMinutes),
          userId: Value(maghrib.userId ?? syncIdentity.userId),
          syncStatus: syncIdentity.shouldEnqueueSync
              ? SyncRecordStatuses.pending
              : SyncRecordStatuses.localOnly,
          updatedAt: now,
          version: maghrib.version + 1,
          sourceDeviceId: Value(syncIdentity.deviceId),
        );
        await _writeMigratedCoreRule(maghrib, updated, syncIdentity);
        previous.add(maghrib);
      }
    });

    await metadata.setValue(coreReminderDefaultsV2MigrationKey, 'true');
    return previous;
  }

  Future<void> _writeMigratedCoreRule(
    ReminderRule original,
    ReminderRule updated,
    SyncWriteIdentity syncIdentity,
  ) async {
    await _database
        .into(_database.reminderRules)
        .insertOnConflictUpdate(updated);
    if (syncIdentity.shouldEnqueueSync) {
      await _enqueueReminderRuleUpsert(
        updated,
        baseVersion: _baseVersionForLocalReminderRule(original),
      );
    }
  }
}

int? _fixedMinutesOf(ReminderRule rule) {
  if (rule.hour != null && rule.minute != null) {
    return rule.hour! * 60 + rule.minute!;
  }
  return rule.fixedTimeMinutes;
}
