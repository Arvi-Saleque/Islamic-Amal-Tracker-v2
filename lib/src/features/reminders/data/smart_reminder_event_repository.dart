import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../../smart/data/smart_event_types.dart';

final smartReminderEventRepositoryProvider =
    Provider<SmartReminderEventRepository>((ref) {
      return SmartReminderEventRepository(
        database: ref.watch(appDatabaseProvider),
        idGenerator: ref.watch(idGeneratorProvider),
      );
    });

class SmartReminderEventRepository {
  SmartReminderEventRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
  }) : _database = database,
       _idGenerator = idGenerator;

  final AppDatabase _database;
  final IdGenerator _idGenerator;

  Future<void> recordLifecycle({
    required String occurrenceId,
    required String reminderRuleId,
    required SmartItemType targetType,
    required String? targetId,
    required SmartReminderType reminderType,
    required DateTime scheduledFor,
    required ReminderLifecycleType lifecycleType,
    DateTime? eventAt,
    String? metadataJson,
  }) async {
    final occurredAt = eventAt ?? DateTime.now();
    final now = DateTime.now();
    await _database
        .into(_database.smartReminderEvents)
        .insert(
          SmartReminderEventsCompanion.insert(
            id: occurrenceId,
            reminderRuleId: Value(reminderRuleId),
            targetType: targetType.value,
            targetId: Value(targetId),
            reminderType: reminderType.value,
            scheduledFor: scheduledFor,
            metadataJson: Value(metadataJson),
            syncStatus: Value(SyncStatus.pendingCreate.value),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
          mode: InsertMode.insertOrIgnore,
        );

    final companion = switch (lifecycleType) {
      ReminderLifecycleType.fired => SmartReminderEventsCompanion(
        firedAt: Value(occurredAt),
      ),
      ReminderLifecycleType.opened => SmartReminderEventsCompanion(
        openedAt: Value(occurredAt),
        actionTaken: Value(SmartReminderActionTaken.opened.value),
      ),
      ReminderLifecycleType.snoozed => SmartReminderEventsCompanion(
        snoozedAt: Value(occurredAt),
        actionTaken: Value(SmartReminderActionTaken.snoozed.value),
      ),
      ReminderLifecycleType.dismissed => SmartReminderEventsCompanion(
        dismissedAt: Value(occurredAt),
        actionTaken: Value(SmartReminderActionTaken.dismissed.value),
      ),
    };
    await _updateEvent(occurrenceId, companion);
  }

  Future<String> recordScheduled({
    String? id,
    String? remoteId,
    String? userId,
    String? reminderRuleId,
    required SmartItemType targetType,
    String? targetId,
    required SmartReminderType reminderType,
    required DateTime scheduledFor,
    String? relatedPrayer,
    SmartRoutineSlot? routineSlot,
    double? effectivenessScore,
    String? sourceVersion,
    String? metadataJson,
    String? syncStatus,
  }) async {
    final now = DateTime.now();
    final eventId = id ?? _idGenerator.newId();
    await _database
        .into(_database.smartReminderEvents)
        .insert(
          SmartReminderEventsCompanion.insert(
            id: eventId,
            remoteId: remoteId == null ? const Value.absent() : Value(remoteId),
            userId: Value(userId),
            reminderRuleId: Value(reminderRuleId),
            targetType: targetType.value,
            targetId: Value(targetId),
            reminderType: reminderType.value,
            scheduledFor: scheduledFor,
            relatedPrayer: Value(relatedPrayer),
            routineSlot: Value(routineSlot?.value),
            effectivenessScore: Value(effectivenessScore),
            sourceVersion: Value(sourceVersion),
            metadataJson: Value(metadataJson),
            syncStatus: Value(syncStatus ?? SyncStatus.pendingCreate.value),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    return eventId;
  }

  Future<bool> markFired(String id, {DateTime? firedAt}) {
    return _updateEvent(
      id,
      SmartReminderEventsCompanion(firedAt: Value(firedAt ?? DateTime.now())),
    );
  }

  Future<bool> markOpened(String id, {DateTime? openedAt}) {
    return _updateEvent(
      id,
      SmartReminderEventsCompanion(
        openedAt: Value(openedAt ?? DateTime.now()),
        actionTaken: Value(SmartReminderActionTaken.opened.value),
      ),
    );
  }

  Future<bool> markSnoozed(String id, {DateTime? snoozedAt}) {
    return _updateEvent(
      id,
      SmartReminderEventsCompanion(
        snoozedAt: Value(snoozedAt ?? DateTime.now()),
        actionTaken: Value(SmartReminderActionTaken.snoozed.value),
      ),
    );
  }

  Future<bool> markDismissed(String id, {DateTime? dismissedAt}) {
    return _updateEvent(
      id,
      SmartReminderEventsCompanion(
        dismissedAt: Value(dismissedAt ?? DateTime.now()),
        actionTaken: Value(SmartReminderActionTaken.dismissed.value),
      ),
    );
  }

  Future<bool> markCompletedAfter(String id, DateTime completedAt) async {
    final event = await (_database.select(
      _database.smartReminderEvents,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
    if (event == null || event.deletedAt != null) {
      return false;
    }

    final referenceAt = event.openedAt ?? event.firedAt ?? event.scheduledFor;
    final elapsed = completedAt.difference(referenceAt).inMinutes;
    return _updateEvent(
      id,
      SmartReminderEventsCompanion(
        completedAfterAt: Value(completedAt),
        completedWithinMinutes: Value(elapsed >= 0 ? elapsed : null),
        actionTaken: Value(SmartReminderActionTaken.completed.value),
      ),
    );
  }

  Future<List<SmartReminderEvent>> getEventsForDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) {
    _validateRange(startDate, endDate);
    final start = AppDateUtils.dateOnly(startDate);
    final endExclusive = AppDateUtils.addCalendarDays(
      AppDateUtils.dateOnly(endDate),
      1,
    );
    final query = _database.select(_database.smartReminderEvents)
      ..where(
        (table) =>
            table.deletedAt.isNull() &
            table.scheduledFor.isBiggerOrEqualValue(start) &
            table.scheduledFor.isSmallerThanValue(endExclusive),
      )
      ..orderBy([(table) => OrderingTerm.desc(table.scheduledFor)]);
    if (userId != null) {
      query.where((table) => table.userId.equals(userId));
    }
    return query.get();
  }

  Future<List<ReminderEffectivenessByType>> getEffectivenessByType({
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) async {
    final filter = _analyticsFilter(
      startDate: startDate,
      endDate: endDate,
      userId: userId,
    );
    final rows = await _database
        .customSelect(
          '''
      SELECT
        reminder_type,
        COUNT(*) AS scheduled_count,
        SUM(CASE WHEN fired_at IS NOT NULL THEN 1 ELSE 0 END) AS fired_count,
        SUM(CASE WHEN opened_at IS NOT NULL THEN 1 ELSE 0 END) AS opened_count,
        SUM(CASE WHEN snoozed_at IS NOT NULL THEN 1 ELSE 0 END) AS snoozed_count,
        SUM(CASE WHEN dismissed_at IS NOT NULL THEN 1 ELSE 0 END)
          AS dismissed_count,
        SUM(CASE WHEN completed_after_at IS NOT NULL THEN 1 ELSE 0 END)
          AS completed_count,
        SUM(CASE WHEN $_ignoredCondition THEN 1 ELSE 0 END) AS ignored_count,
        AVG(effectiveness_score) AS average_effectiveness
      FROM smart_reminder_events
      WHERE ${filter.whereClause}
      GROUP BY reminder_type
      ORDER BY completed_count DESC, reminder_type ASC
      ''',
          variables: filter.variables,
          readsFrom: {_database.smartReminderEvents},
        )
        .get();
    return rows.map(ReminderEffectivenessByType.fromRow).toList();
  }

  Future<List<IgnoredReminderPattern>> getIgnoredReminderPatterns({
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) async {
    final filter = _analyticsFilter(
      startDate: startDate,
      endDate: endDate,
      userId: userId,
    );
    final rows = await _database
        .customSelect(
          '''
      SELECT
        reminder_type,
        related_prayer,
        routine_slot,
        CAST(strftime('%H', scheduled_for, 'unixepoch', 'localtime') AS INTEGER)
          AS scheduled_hour,
        COUNT(*) AS ignored_count
      FROM smart_reminder_events
      WHERE ${filter.whereClause} AND $_ignoredCondition
      GROUP BY reminder_type, related_prayer, routine_slot, scheduled_hour
      ORDER BY ignored_count DESC, reminder_type ASC, scheduled_hour ASC
      ''',
          variables: filter.variables,
          readsFrom: {_database.smartReminderEvents},
        )
        .get();
    return rows.map(IgnoredReminderPattern.fromRow).toList();
  }

  Future<List<BestReminderWindowForTarget>> getBestReminderWindowsForTarget({
    required SmartItemType targetType,
    String? targetId,
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) async {
    final filter = _analyticsFilter(
      startDate: startDate,
      endDate: endDate,
      userId: userId,
    );
    final targetIdClause = targetId == null
        ? 'target_id IS NULL'
        : 'target_id = ?';
    final variables = <Variable<Object>>[
      ...filter.variables,
      Variable<String>(targetType.value),
      if (targetId != null) Variable<String>(targetId),
    ];
    final rows = await _database
        .customSelect(
          '''
      SELECT
        CAST(strftime('%H', scheduled_for, 'unixepoch', 'localtime') AS INTEGER)
          AS scheduled_hour,
        related_prayer,
        routine_slot,
        COUNT(*) AS scheduled_count,
        SUM(CASE WHEN opened_at IS NOT NULL THEN 1 ELSE 0 END) AS opened_count,
        SUM(CASE WHEN completed_after_at IS NOT NULL THEN 1 ELSE 0 END)
          AS completed_count,
        CAST(
          SUM(CASE WHEN completed_after_at IS NOT NULL THEN 1 ELSE 0 END)
          AS REAL
        ) / COUNT(*) AS completion_rate,
        AVG(effectiveness_score) AS average_effectiveness
      FROM smart_reminder_events
      WHERE ${filter.whereClause}
        AND target_type = ?
        AND $targetIdClause
      GROUP BY scheduled_hour, related_prayer, routine_slot
      ORDER BY completion_rate DESC, average_effectiveness DESC,
        opened_count DESC, scheduled_hour ASC
      ''',
          variables: variables,
          readsFrom: {_database.smartReminderEvents},
        )
        .get();
    return rows.map(BestReminderWindowForTarget.fromRow).toList();
  }

  @Deprecated('Use recordScheduled instead.')
  Future<String> insertScheduledReminderEvent({
    String? id,
    String? remoteId,
    String? userId,
    String? reminderRuleId,
    required SmartItemType targetType,
    String? targetId,
    required SmartReminderType reminderType,
    required DateTime scheduledFor,
    String? relatedPrayer,
    SmartRoutineSlot? routineSlot,
    double? effectivenessScore,
    String? sourceVersion,
    String? metadataJson,
    String? syncStatus,
  }) {
    return recordScheduled(
      id: id,
      remoteId: remoteId,
      userId: userId,
      reminderRuleId: reminderRuleId,
      targetType: targetType,
      targetId: targetId,
      reminderType: reminderType,
      scheduledFor: scheduledFor,
      relatedPrayer: relatedPrayer,
      routineSlot: routineSlot,
      effectivenessScore: effectivenessScore,
      sourceVersion: sourceVersion,
      metadataJson: metadataJson,
      syncStatus: syncStatus,
    );
  }

  @Deprecated('Use markFired instead.')
  Future<bool> markReminderFired(String id, {DateTime? firedAt}) {
    return markFired(id, firedAt: firedAt);
  }

  @Deprecated('Use markOpened instead.')
  Future<bool> markReminderOpened(String id, {DateTime? openedAt}) {
    return markOpened(id, openedAt: openedAt);
  }

  @Deprecated('Use markSnoozed instead.')
  Future<bool> markReminderSnoozed(String id, {DateTime? snoozedAt}) {
    return markSnoozed(id, snoozedAt: snoozedAt);
  }

  @Deprecated('Use markDismissed instead.')
  Future<bool> markReminderDismissed(String id, {DateTime? dismissedAt}) {
    return markDismissed(id, dismissedAt: dismissedAt);
  }

  @Deprecated('Use markCompletedAfter instead.')
  Future<bool> markReminderCompletedAfter(String id, DateTime completedAt) {
    return markCompletedAfter(id, completedAt);
  }

  @Deprecated('Use getEventsForDateRange instead.')
  Future<List<SmartReminderEvent>> getReminderEventsByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) {
    return getEventsForDateRange(
      startDate: startDate,
      endDate: endDate,
      userId: userId,
    );
  }

  @Deprecated('Use getEffectivenessByType instead.')
  Future<List<ReminderEffectivenessByType>> getReminderEffectivenessByType({
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) {
    return getEffectivenessByType(
      startDate: startDate,
      endDate: endDate,
      userId: userId,
    );
  }

  Future<bool> _updateEvent(
    String id,
    SmartReminderEventsCompanion companion,
  ) async {
    final existing = await (_database.select(
      _database.smartReminderEvents,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
    if (existing == null || existing.deletedAt != null) {
      return false;
    }
    final syncStatus = existing.syncStatus == SyncStatus.pendingCreate.value
        ? SyncStatus.pendingCreate.value
        : SyncStatus.pendingUpdate.value;
    final rows =
        await (_database.update(
          _database.smartReminderEvents,
        )..where((table) => table.id.equals(id))).write(
          companion.copyWith(
            syncStatus: Value(syncStatus),
            updatedAt: Value(DateTime.now()),
          ),
        );
    return rows > 0;
  }

  _AnalyticsFilter _analyticsFilter({
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) {
    _validateRange(startDate, endDate);
    final start = AppDateUtils.dateOnly(startDate);
    final endExclusive = AppDateUtils.addCalendarDays(
      AppDateUtils.dateOnly(endDate),
      1,
    );
    final clauses = <String>[
      'deleted_at IS NULL',
      'scheduled_for >= ?',
      'scheduled_for < ?',
    ];
    final variables = <Variable<Object>>[
      Variable<DateTime>(start),
      Variable<DateTime>(endExclusive),
    ];
    if (userId != null) {
      clauses.add('user_id = ?');
      variables.add(Variable<String>(userId));
    }
    return _AnalyticsFilter(clauses.join(' AND '), variables);
  }

  void _validateRange(DateTime startDate, DateTime endDate) {
    if (AppDateUtils.dateOnly(
      endDate,
    ).isBefore(AppDateUtils.dateOnly(startDate))) {
      throw ArgumentError.value(
        endDate,
        'endDate',
        'Must be on or after startDate',
      );
    }
  }
}

enum ReminderLifecycleType { fired, opened, snoozed, dismissed }

final _ignoredCondition =
    '''
(
  action_taken = '${SmartReminderActionTaken.ignored.value}'
  OR (
    fired_at IS NOT NULL
    AND opened_at IS NULL
    AND snoozed_at IS NULL
    AND dismissed_at IS NULL
    AND completed_after_at IS NULL
  )
)
''';

class ReminderEffectivenessByType {
  const ReminderEffectivenessByType({
    required this.reminderType,
    required this.scheduledCount,
    required this.firedCount,
    required this.openedCount,
    required this.snoozedCount,
    required this.dismissedCount,
    required this.completedCount,
    required this.ignoredCount,
    required this.averageEffectiveness,
  });

  factory ReminderEffectivenessByType.fromRow(QueryRow row) {
    return ReminderEffectivenessByType(
      reminderType: row.read<String>('reminder_type'),
      scheduledCount: row.read<int>('scheduled_count'),
      firedCount: row.read<int>('fired_count'),
      openedCount: row.read<int>('opened_count'),
      snoozedCount: row.read<int>('snoozed_count'),
      dismissedCount: row.read<int>('dismissed_count'),
      completedCount: row.read<int>('completed_count'),
      ignoredCount: row.read<int>('ignored_count'),
      averageEffectiveness: row.readNullable<double>('average_effectiveness'),
    );
  }

  final String reminderType;
  final int scheduledCount;
  final int firedCount;
  final int openedCount;
  final int snoozedCount;
  final int dismissedCount;
  final int completedCount;
  final int ignoredCount;
  final double? averageEffectiveness;
}

class IgnoredReminderPattern {
  const IgnoredReminderPattern({
    required this.reminderType,
    required this.relatedPrayer,
    required this.routineSlot,
    required this.scheduledHour,
    required this.ignoredCount,
  });

  factory IgnoredReminderPattern.fromRow(QueryRow row) {
    return IgnoredReminderPattern(
      reminderType: row.read<String>('reminder_type'),
      relatedPrayer: row.readNullable<String>('related_prayer'),
      routineSlot: row.readNullable<String>('routine_slot'),
      scheduledHour: row.read<int>('scheduled_hour'),
      ignoredCount: row.read<int>('ignored_count'),
    );
  }

  final String reminderType;
  final String? relatedPrayer;
  final String? routineSlot;
  final int scheduledHour;
  final int ignoredCount;
}

class BestReminderWindowForTarget {
  const BestReminderWindowForTarget({
    required this.scheduledHour,
    required this.relatedPrayer,
    required this.routineSlot,
    required this.scheduledCount,
    required this.openedCount,
    required this.completedCount,
    required this.completionRate,
    required this.averageEffectiveness,
  });

  factory BestReminderWindowForTarget.fromRow(QueryRow row) {
    return BestReminderWindowForTarget(
      scheduledHour: row.read<int>('scheduled_hour'),
      relatedPrayer: row.readNullable<String>('related_prayer'),
      routineSlot: row.readNullable<String>('routine_slot'),
      scheduledCount: row.read<int>('scheduled_count'),
      openedCount: row.read<int>('opened_count'),
      completedCount: row.read<int>('completed_count'),
      completionRate: row.read<double>('completion_rate'),
      averageEffectiveness: row.readNullable<double>('average_effectiveness'),
    );
  }

  final int scheduledHour;
  final String? relatedPrayer;
  final String? routineSlot;
  final int scheduledCount;
  final int openedCount;
  final int completedCount;
  final double completionRate;
  final double? averageEffectiveness;
}

class _AnalyticsFilter {
  const _AnalyticsFilter(this.whereClause, this.variables);

  final String whereClause;
  final List<Variable<Object>> variables;
}
