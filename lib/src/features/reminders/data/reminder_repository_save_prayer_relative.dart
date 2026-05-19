part of 'reminder_repository.dart';

extension ReminderRepositorySavePrayerRelativeExtension on ReminderRepository {
  Future<ReminderRule> savePrayerRelativeReminder({
    required ReminderTargetType targetType,
    required String targetId,
    required String title,
    required ReminderScheduleType scheduleType,
    required String anchorPrayer,
    required int anchorOffset,
    ReminderTone tone = ReminderTone.gentle,
    String? note,
    String? categoryId,
  }) async {
    final now = DateTime.now();
    final existing = await getRuleForTarget(
      targetType: targetType,
      targetId: targetId,
    );

    return _database.transaction(() async {
      if (existing == null) {
        final id = _idGenerator.newId();

        await _database
            .into(_database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: id,
                targetType: targetType.value,
                targetId: targetId,
                title: title.trim(),
                scheduleType: Value(scheduleType.value),
                anchorPrayer: Value(anchorPrayer),
                anchorOffset: Value(anchorOffset),
                tone: Value(tone.value),
                note: Value(note),
                categoryId: Value(categoryId),
                syncStatus: Value(SyncStatus.pendingCreate.value),
                createdAt: now,
                updatedAt: now,
              ),
            );
        await _setTrackerItemReminderFlag(
          _database,
          targetType,
          targetId,
          true,
          now,
        );
      } else {
        await (_database.update(
          _database.reminderRules,
        )..where((rule) => rule.id.equals(existing.id))).write(
          ReminderRulesCompanion(
            title: Value(title.trim()),
            scheduleType: Value(scheduleType.value),
            hour: const Value(null),
            minute: const Value(null),
            daysOfWeek: const Value(null),
            anchorPrayer: Value(anchorPrayer),
            anchorOffset: Value(anchorOffset),
            tone: Value(tone.value),
            note: Value(note),
            categoryId: Value(categoryId),
            isEnabled: const Value(true),
            syncStatus: Value(SyncStatus.pendingUpdate.value),
            updatedAt: Value(now),
            deletedAt: const Value(null),
          ),
        );
        await _setTrackerItemReminderFlag(
          _database,
          targetType,
          targetId,
          true,
          now,
        );
      }

      return (await getRuleForTarget(
        targetType: targetType,
        targetId: targetId,
      ))!;
    });
  }
}
