part of 'reminder_repository.dart';

extension ReminderRepositoryDisableExtension on ReminderRepository {
  Future<void> disableReminderForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) async {
    final now = DateTime.now();
    final key = ReminderTargetKey.local(
      targetType: targetType,
      targetId: targetId,
    );
    final existingRules = await getRulesForTarget(
      targetType: targetType,
      targetId: targetId,
    );

    await _database.transaction(() async {
      if (existingRules.isNotEmpty) {
        if (existingRules.any((rule) => rule.isCore || !rule.canDisable)) {
          return; // Block disabling core reminders
        }
        await (_database.update(_database.reminderRules)..where(
              (rule) =>
                  rule.matchesReminderTargetKey(key) & rule.deletedAt.isNull(),
            ))
            .write(
              ReminderRulesCompanion(
                isEnabled: const Value(false),
                syncStatus: Value(SyncStatus.pendingUpdate.value),
                updatedAt: Value(now),
              ),
            );
      }
      await _setTrackerItemReminderFlag(
        _database,
        targetType,
        targetId,
        false,
        now,
      );
    });
  }

  Future<int> repairDuplicateReminderRules() async {
    final duplicateGroups = await getActiveDuplicateRuleGroups();
    if (duplicateGroups.isEmpty) return 0;

    final now = DateTime.now();
    var fixedCount = 0;

    await _database.transaction(() async {
      for (final group in duplicateGroups) {
        for (final duplicate in group.duplicates) {
          await (_database.update(
            _database.reminderRules,
          )..where((rule) => rule.id.equals(duplicate.id))).write(
            ReminderRulesCompanion(
              isEnabled: const Value(false),
              syncStatus: Value(SyncStatus.pendingDelete.value),
              updatedAt: Value(now),
              deletedAt: Value(now),
            ),
          );
          fixedCount++;
        }
      }
    });

    return fixedCount;
  }
}
