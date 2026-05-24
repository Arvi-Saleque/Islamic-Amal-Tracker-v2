part of 'reminder_repository.dart';

extension ReminderRepositoryQueriesExtension on ReminderRepository {
  Stream<ReminderRule?> watchRuleForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) {
    final query = _database.select(_database.reminderRules)
      ..where(
        (rule) =>
            rule.targetType.equals(targetType.value) &
            rule.targetId.equals(targetId),
      )
      ..limit(1);

    return query.watchSingleOrNull();
  }

  Stream<List<ReminderRule>> watchRulesForTargets({
    required ReminderTargetType targetType,
    required List<String> targetIds,
  }) {
    if (targetIds.isEmpty) {
      return Stream.value(const <ReminderRule>[]);
    }

    final query = _database.select(_database.reminderRules)
      ..where(
        (rule) =>
            rule.targetType.equals(targetType.value) &
            rule.targetId.isIn(targetIds),
      );

    return query.watch();
  }

  Stream<List<ReminderRule>> watchEnabledRules() {
    final query = _database.select(_database.reminderRules)
      ..where((rule) => rule.isEnabled.equals(true) & rule.deletedAt.isNull());

    return query.watch();
  }

  Future<List<ReminderRule>> getPrayerRelativeRules() {
    final query = _database.select(_database.reminderRules)
      ..where(
        (rule) =>
            rule.isEnabled.equals(true) &
            rule.deletedAt.isNull() &
            (rule.anchorPrayer.isNotNull() | rule.prayerName.isNotNull()) &
            rule.scheduleType.isIn(const [
              'before_prayer',
              'after_prayer',
              'before_prayer_start',
              'after_prayer_start',
              'before_prayer_end',
              'before_jamaah',
              'after_jamaah',
            ]),
      );
    return query.get();
  }

  Future<ReminderRule?> getRuleForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) {
    final query = _database.select(_database.reminderRules)
      ..where(
        (rule) =>
            rule.targetType.equals(targetType.value) &
            rule.targetId.equals(targetId),
      )
      ..limit(1);

    return query.getSingleOrNull();
  }
}
