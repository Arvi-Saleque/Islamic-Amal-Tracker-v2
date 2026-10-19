part of 'reminder_repository.dart';

extension ReminderRepositoryDisableExtension on ReminderRepository {
  Future<void> disableReminderForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) async {
    final syncIdentity = await _syncIdentity();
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
            userId: Value(rule.userId ?? syncIdentity.userId),
            syncStatus: syncIdentity.shouldEnqueueSync
                ? SyncRecordStatuses.pending
                : SyncRecordStatuses.localOnly,
            updatedAt: now,
            deletedAt: Value(now),
            version: rule.version + 1,
            sourceDeviceId: Value(syncIdentity.deviceId),
          );
          await _database
              .into(_database.reminderRules)
              .insertOnConflictUpdate(deleted);
          if (syncIdentity.shouldEnqueueSync) {
            await _enqueueReminderRuleDelete(
              deleted,
              baseVersion: _baseVersionForLocalReminderRule(rule),
            );
          }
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

  /// Returns the rule as stored after the change, or `null` when no rule has
  /// [ruleId]. Callers must schedule that returned rule: their own copy still
  /// carries the old `isEnabled`, and the schedulers skip disabled rules.
  Future<ReminderRule?> toggleReminderEnabled(
    String ruleId,
    bool isEnabled,
  ) async {
    final syncIdentity = await _syncIdentity();
    final now = DateTime.now().toUtc();
    final rule = await _getReminderRule(ruleId);
    if (rule == null) return null;

    final updated = rule.copyWith(
      isEnabled: isEnabled,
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

  Future<int> repairDuplicateReminderRules() async {
    final duplicateGroups = await getActiveDuplicateRuleGroups();
    if (duplicateGroups.isEmpty) return 0;

    final syncIdentity = await _syncIdentity();
    final now = DateTime.now().toUtc();
    var fixedCount = 0;

    await _syncTransaction.runSyncWrite(() async {
      for (final group in duplicateGroups) {
        for (final duplicate in group.duplicates) {
          final deleted = duplicate.copyWith(
            isEnabled: false,
            userId: Value(duplicate.userId ?? syncIdentity.userId),
            syncStatus: syncIdentity.shouldEnqueueSync
                ? SyncRecordStatuses.pending
                : SyncRecordStatuses.localOnly,
            updatedAt: now,
            deletedAt: Value(now),
            version: duplicate.version + 1,
            sourceDeviceId: Value(syncIdentity.deviceId),
          );
          await _database
              .into(_database.reminderRules)
              .insertOnConflictUpdate(deleted);
          if (syncIdentity.shouldEnqueueSync) {
            await _enqueueReminderRuleDelete(
              deleted,
              baseVersion: _baseVersionForLocalReminderRule(duplicate),
            );
          }
          fixedCount++;
        }
      }
    });

    return fixedCount;
  }
}
