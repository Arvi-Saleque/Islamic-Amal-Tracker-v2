part of 'reminder_repository.dart';

extension ReminderRepositoryDisableExtension on ReminderRepository {
  Future<void> disableReminderForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) async {
    final now = DateTime.now();
    final existing = await getRuleForTarget(
      targetType: targetType,
      targetId: targetId,
    );

    await _database.transaction(() async {
      if (existing != null) {
        if (existing.isCore || !existing.canDisable) {
          return; // Block disabling core reminders
        }
        await (_database.update(
          _database.reminderRules,
        )..where((rule) => rule.id.equals(existing.id))).write(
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
}
