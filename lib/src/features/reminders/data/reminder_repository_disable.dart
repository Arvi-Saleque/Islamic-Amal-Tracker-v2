part of 'reminder_repository.dart';

extension ReminderRepositoryDisableExtension on ReminderRepository {
  Future<void> disableReminderForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) async {
    final deviceId = await _deviceIdService.getOrCreateDeviceId();
    final now = DateTime.now().toUtc();
    final key = ReminderTargetKey.local(
      targetType: targetType,
      targetId: targetId,
    );
    final existingRules = await getRulesForTarget(
      targetType: targetType,
      targetId: targetId,
    );

    await _syncTransaction.runSyncWrite(() async {
      if (existingRules.isNotEmpty) {
        if (existingRules.any((rule) => rule.isCore || !rule.canDisable)) {
          return; // Block disabling core reminders
        }
        for (final rule in existingRules.where(
          (rule) =>
              rule.deletedAt == null &&
              rule.targetType == key.targetType &&
              rule.targetId == key.targetId,
        )) {
          final deleted = rule.copyWith(
            isEnabled: false,
            syncStatus: SyncRecordStatuses.pending,
            updatedAt: now,
            deletedAt: Value(now),
            version: rule.version + 1,
            sourceDeviceId: Value(deviceId),
          );
          await _database
              .into(_database.reminderRules)
              .insertOnConflictUpdate(deleted);
          await _enqueueReminderRuleDelete(deleted, baseVersion: rule.version);
        }
      }
      await _setTrackerItemReminderFlag(
        _trackerRepository,
        targetType,
        targetId,
        false,
      );
    });
  }

  Future<int> repairDuplicateReminderRules() async {
    final duplicateGroups = await getActiveDuplicateRuleGroups();
    if (duplicateGroups.isEmpty) return 0;

    final deviceId = await _deviceIdService.getOrCreateDeviceId();
    final now = DateTime.now().toUtc();
    var fixedCount = 0;

    await _syncTransaction.runSyncWrite(() async {
      for (final group in duplicateGroups) {
        for (final duplicate in group.duplicates) {
          final deleted = duplicate.copyWith(
            isEnabled: false,
            syncStatus: SyncRecordStatuses.pending,
            updatedAt: now,
            deletedAt: Value(now),
            version: duplicate.version + 1,
            sourceDeviceId: Value(deviceId),
          );
          await _database
              .into(_database.reminderRules)
              .insertOnConflictUpdate(deleted);
          await _enqueueReminderRuleDelete(
            deleted,
            baseVersion: duplicate.version,
          );
          fixedCount++;
        }
      }
    });

    return fixedCount;
  }
}
