part of 'reminder_repository.dart';

extension ReminderRepositoryQueriesExtension on ReminderRepository {
  Stream<ReminderRule?> watchRuleForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) {
    final key = ReminderTargetKey.local(
      targetType: targetType,
      targetId: targetId,
    );
    final query = _database.select(_database.reminderRules)
      ..where((rule) => rule.matchesReminderTargetKey(key))
      ..orderBy([
        (rule) => OrderingTerm.desc(rule.isEnabled),
        (rule) => OrderingTerm.desc(rule.updatedAt),
        (rule) => OrderingTerm.asc(rule.id),
      ])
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
            rule.targetType.equals(
              ReminderTargetKey.localTargetType(targetType).targetType,
            ) &
            rule.targetId.isIn(targetIds),
      );

    return query.watch();
  }

  Stream<List<ReminderRule>> watchEnabledRules() {
    final query = _database.select(_database.reminderRules)
      ..where((rule) => rule.isEnabled.equals(true) & rule.deletedAt.isNull());

    return query.watch();
  }

  Stream<List<ReminderRule>> watchAllActiveRules() {
    final query = _database.select(_database.reminderRules)
      ..where((rule) => rule.deletedAt.isNull());

    return query.watch();
  }

  Future<List<ReminderRule>> getAllRulesForAlarmReconciliation() {
    final query = _database.select(_database.reminderRules)
      ..orderBy([
        (rule) => OrderingTerm.asc(rule.updatedAt),
        (rule) => OrderingTerm.asc(rule.id),
      ]);
    return query.get();
  }

  Future<List<ReminderRule>> getAllPrayerRelativeRulesForAlarmReconciliation() {
    final query = _database.select(_database.reminderRules)
      ..where(
        (rule) =>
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
      )
      ..orderBy([
        (rule) => OrderingTerm.asc(rule.updatedAt),
        (rule) => OrderingTerm.asc(rule.id),
      ]);
    return query.get();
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
    final key = ReminderTargetKey.local(
      targetType: targetType,
      targetId: targetId,
    );
    final query = _database.select(_database.reminderRules)
      ..where((rule) => rule.matchesReminderTargetKey(key))
      ..orderBy([
        (rule) => OrderingTerm.desc(rule.isEnabled),
        (rule) => OrderingTerm.desc(rule.updatedAt),
        (rule) => OrderingTerm.asc(rule.id),
      ])
      ..limit(1);

    return query.getSingleOrNull();
  }

  Future<List<ReminderRule>> getRulesForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) {
    final key = ReminderTargetKey.local(
      targetType: targetType,
      targetId: targetId,
    );
    final query = _database.select(_database.reminderRules)
      ..where((rule) => rule.matchesReminderTargetKey(key))
      ..orderBy([
        (rule) => OrderingTerm.desc(rule.isEnabled),
        (rule) => OrderingTerm.desc(rule.updatedAt),
        (rule) => OrderingTerm.asc(rule.id),
      ]);

    return query.get();
  }

  Future<List<ReminderRule>> getActiveRulesForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) {
    final key = ReminderTargetKey.local(
      targetType: targetType,
      targetId: targetId,
    );
    final query = _database.select(_database.reminderRules)
      ..where(
        (rule) =>
            rule.matchesReminderTargetKey(key) &
            rule.isEnabled.equals(true) &
            rule.deletedAt.isNull(),
      )
      ..orderBy([
        (rule) => OrderingTerm.desc(rule.updatedAt),
        (rule) => OrderingTerm.asc(rule.id),
      ]);

    return query.get();
  }

  Future<List<ReminderRuleDuplicateGroup>>
  getActiveDuplicateRuleGroups() async {
    final activeRules =
        await (_database.select(_database.reminderRules)
              ..where(
                (rule) => rule.isEnabled.equals(true) & rule.deletedAt.isNull(),
              )
              ..orderBy([
                (rule) => OrderingTerm.asc(rule.targetType),
                (rule) => OrderingTerm.asc(rule.targetId),
                (rule) => OrderingTerm.desc(rule.updatedAt),
                (rule) => OrderingTerm.asc(rule.id),
              ]))
            .get();
    final groups = <String, List<ReminderRule>>{};
    for (final rule in activeRules) {
      final key = '${rule.targetType}:${rule.targetId}';
      groups.putIfAbsent(key, () => <ReminderRule>[]).add(rule);
    }

    final duplicateGroups = <ReminderRuleDuplicateGroup>[];
    for (final rules in groups.values) {
      if (rules.length <= 1) continue;
      final keeper = _selectReminderRuleKeeper(rules);
      duplicateGroups.add(
        ReminderRuleDuplicateGroup(
          targetType: rules.first.targetType,
          targetId: rules.first.targetId,
          keeper: keeper,
          duplicates: rules
              .where((rule) => rule.id != keeper.id)
              .toList(growable: false),
        ),
      );
    }
    return duplicateGroups;
  }
}

class ReminderRuleDuplicateGroup {
  const ReminderRuleDuplicateGroup({
    required this.targetType,
    required this.targetId,
    required this.keeper,
    required this.duplicates,
  });

  final String targetType;
  final String targetId;
  final ReminderRule keeper;
  final List<ReminderRule> duplicates;
}

ReminderRule _selectReminderRuleKeeper(List<ReminderRule> rules) {
  final sorted = [...rules]
    ..sort((a, b) {
      final activeCompare = _activeRank(b).compareTo(_activeRank(a));
      if (activeCompare != 0) return activeCompare;
      final updatedCompare = b.updatedAt.compareTo(a.updatedAt);
      if (updatedCompare != 0) return updatedCompare;
      final createdCompare = b.createdAt.compareTo(a.createdAt);
      if (createdCompare != 0) return createdCompare;
      return a.id.compareTo(b.id);
    });
  return sorted.first;
}

int _activeRank(ReminderRule rule) =>
    rule.isEnabled && rule.deletedAt == null ? 1 : 0;
