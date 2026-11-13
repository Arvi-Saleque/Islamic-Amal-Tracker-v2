part of 'reminder_repository.dart';

extension ReminderRepositoryScheduleExtension on ReminderRepository {
  /// Gives rule [ruleId] the "when" of [schedule] and changes nothing else
  /// (title, keys, delivery, mission, core flags stay). Null when the rule
  /// is gone. Callers reschedule it.
  Future<ReminderRule?> replaceReminderSchedule({
    required String ruleId,
    required ReminderScheduleSnapshot schedule,
  }) async {
    final syncIdentity = await _syncIdentity();
    final now = DateTime.now().toUtc();
    final rule = await _getReminderRule(ruleId);
    if (rule == null || rule.deletedAt != null) return null;

    final updated = schedule
        .applyTo(rule)
        .copyWith(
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
