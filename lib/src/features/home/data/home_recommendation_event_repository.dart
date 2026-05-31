import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../../smart/data/smart_event_types.dart';

final homeRecommendationEventRepositoryProvider =
    Provider<HomeRecommendationEventRepository>((ref) {
      return HomeRecommendationEventRepository(
        database: ref.watch(appDatabaseProvider),
        idGenerator: ref.watch(idGeneratorProvider),
      );
    });

class HomeRecommendationEventRepository {
  HomeRecommendationEventRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
  }) : _database = database,
       _idGenerator = idGenerator;

  final AppDatabase _database;
  final IdGenerator _idGenerator;

  Future<String> recordShown({
    String? id,
    String? remoteId,
    String? userId,
    DateTime? shownAt,
    DateTime? shownDate,
    required SmartRecommendationType recommendationType,
    SmartItemType? targetType,
    String? targetId,
    String? targetTitleSnapshot,
    required SmartReasonCode reasonCode,
    double? score,
    int? priorityRank,
    String? destination,
    String? sourceVersion,
    String? metadataJson,
    String? syncStatus,
  }) async {
    final resolvedId = id ?? _idGenerator.newId();
    final resolvedShownAt = shownAt ?? DateTime.now();
    final resolvedShownDate = AppDateUtils.dateOnly(
      shownDate ?? resolvedShownAt,
    );
    final now = DateTime.now();

    // Repository-level duplicate protection (stable fingerprint: type, reason, target, date)
    final duplicateQuery = _database.select(_database.homeRecommendationEvents)
      ..where((event) {
        var predicate =
            event.recommendationType.equals(recommendationType.value) &
            event.reasonCode.equals(reasonCode.value) &
            event.shownDate.equals(resolvedShownDate) &
            event.deletedAt.isNull();

        if (targetType != null) {
          predicate = predicate & event.targetType.equals(targetType.value);
        } else {
          predicate = predicate & event.targetType.isNull();
        }

        if (targetId != null) {
          predicate = predicate & event.targetId.equals(targetId);
        } else {
          predicate = predicate & event.targetId.isNull();
        }

        return predicate;
      })
      ..limit(1);

    final existing = await duplicateQuery.getSingleOrNull();
    if (existing != null) {
      return existing.id;
    }

    await _database
        .into(_database.homeRecommendationEvents)
        .insert(
          HomeRecommendationEventsCompanion.insert(
            id: resolvedId,
            remoteId: remoteId == null ? const Value.absent() : Value(remoteId),
            userId: Value(userId),
            shownAt: resolvedShownAt,
            shownDate: resolvedShownDate,
            recommendationType: recommendationType.value,
            targetType: Value(targetType?.value),
            targetId: Value(targetId),
            targetTitleSnapshot: Value(targetTitleSnapshot),
            reasonCode: reasonCode.value,
            score: Value(score),
            priorityRank: Value(priorityRank),
            destination: Value(destination),
            sourceVersion: Value(sourceVersion),
            metadataJson: Value(metadataJson),
            syncStatus: Value(syncStatus ?? SyncStatus.pendingCreate.value),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    return resolvedId;
  }

  Future<String> recordShownOnce({
    String? id,
    String? remoteId,
    String? userId,
    DateTime? shownAt,
    DateTime? shownDate,
    required SmartRecommendationType recommendationType,
    SmartItemType? targetType,
    String? targetId,
    String? targetTitleSnapshot,
    required SmartReasonCode reasonCode,
    double? score,
    int? priorityRank,
    String? destination,
    String? sourceVersion,
    String? metadataJson,
    String? syncStatus,
    Duration duplicateWindow = const Duration(hours: 1),
  }) async {
    final resolvedShownAt = shownAt ?? DateTime.now();
    final windowStart = resolvedShownAt.subtract(duplicateWindow);

    final query = _database.select(_database.homeRecommendationEvents)
      ..where((event) {
        var predicate =
            event.recommendationType.equals(recommendationType.value) &
            event.reasonCode.equals(reasonCode.value) &
            event.shownAt.isBiggerOrEqualValue(windowStart) &
            event.deletedAt.isNull();

        if (targetType != null) {
          predicate = predicate & event.targetType.equals(targetType.value);
        } else {
          predicate = predicate & event.targetType.isNull();
        }

        if (targetId != null) {
          predicate = predicate & event.targetId.equals(targetId);
        } else {
          predicate = predicate & event.targetId.isNull();
        }

        return predicate;
      })
      ..orderBy([(t) => OrderingTerm.desc(t.shownAt)])
      ..limit(1);

    final existing = await query.getSingleOrNull();
    if (existing != null) {
      return existing.id;
    }

    return recordShown(
      id: id,
      remoteId: remoteId,
      userId: userId,
      shownAt: shownAt,
      shownDate: shownDate,
      recommendationType: recommendationType,
      targetType: targetType,
      targetId: targetId,
      targetTitleSnapshot: targetTitleSnapshot,
      reasonCode: reasonCode,
      score: score,
      priorityRank: priorityRank,
      destination: destination,
      sourceVersion: sourceVersion,
      metadataJson: metadataJson,
      syncStatus: syncStatus,
    );
  }

  Future<bool> markTapped(String id, {DateTime? tappedAt}) {
    return _writeLifecycleUpdate(
      id,
      tappedAt: Value(tappedAt ?? DateTime.now()),
    );
  }

  Future<bool> markDismissed(String id, {DateTime? dismissedAt}) {
    return _writeLifecycleUpdate(
      id,
      dismissedAt: Value(dismissedAt ?? DateTime.now()),
    );
  }

  Future<bool> markCompletedAfter(String id, DateTime completedAt) async {
    final recommendation = await _getActiveRecommendation(id);
    if (recommendation == null) {
      return false;
    }

    final elapsedMinutes = completedAt
        .difference(recommendation.tappedAt ?? recommendation.shownAt)
        .inMinutes;
    final updatedCount =
        await (_database.update(
          _database.homeRecommendationEvents,
        )..where((event) => event.id.equals(id))).write(
          HomeRecommendationEventsCompanion(
            completedAfterAt: Value(completedAt),
            completedWithinMinutes: Value(
              elapsedMinutes < 0 ? null : elapsedMinutes,
            ),
            syncStatus: Value(
              _syncStatusAfterUpdate(recommendation.syncStatus),
            ),
            updatedAt: Value(DateTime.now()),
          ),
        );
    return updatedCount > 0;
  }

  Future<List<HomeRecommendationEvent>> getRecommendationsByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) {
    final normalizedStart = AppDateUtils.dateOnly(startDate);
    final normalizedEnd = AppDateUtils.dateOnly(endDate);
    _validateRange(normalizedStart, normalizedEnd);

    final query = _database.select(_database.homeRecommendationEvents)
      ..where((event) {
        var predicate =
            event.shownDate.isBiggerOrEqualValue(normalizedStart) &
            event.shownDate.isSmallerOrEqualValue(normalizedEnd) &
            event.deletedAt.isNull();
        if (userId != null) {
          predicate = predicate & event.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(event) => OrderingTerm.desc(event.shownAt)]);
    return query.get();
  }

  Future<List<HomeRecommendationEvent>> getRecentForTarget({
    required SmartItemType targetType,
    required String? targetId,
    String? userId,
    DateTime? since,
    int limit = 20,
  }) {
    _validateLimit(limit);
    final query = _database.select(_database.homeRecommendationEvents)
      ..where((event) {
        var predicate =
            event.targetType.equals(targetType.value) &
            event.deletedAt.isNull();
        predicate =
            predicate &
            (targetId == null
                ? event.targetId.isNull()
                : event.targetId.equals(targetId));
        if (since != null) {
          predicate = predicate & event.shownAt.isBiggerOrEqualValue(since);
        }
        if (userId != null) {
          predicate = predicate & event.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(event) => OrderingTerm.desc(event.shownAt)])
      ..limit(limit);
    return query.get();
  }

  Future<List<HomeRecommendationTypeStats>> getStatsByType({
    DateTime? startDate,
    DateTime? endDate,
    String? userId,
  }) async {
    final where = <String>['deleted_at IS NULL'];
    final variables = <Variable<Object>>[];
    if (startDate != null) {
      where.add('shown_date >= ?');
      variables.add(Variable<DateTime>(AppDateUtils.dateOnly(startDate)));
    }
    if (endDate != null) {
      where.add('shown_date <= ?');
      variables.add(Variable<DateTime>(AppDateUtils.dateOnly(endDate)));
    }
    if (startDate != null && endDate != null) {
      _validateRange(
        AppDateUtils.dateOnly(startDate),
        AppDateUtils.dateOnly(endDate),
      );
    }
    if (userId != null) {
      where.add('user_id = ?');
      variables.add(Variable<String>(userId));
    }

    final rows = await _database
        .customSelect(
          '''
          SELECT
            recommendation_type,
            COUNT(*) AS shown_count,
            SUM(CASE WHEN tapped_at IS NOT NULL THEN 1 ELSE 0 END)
              AS tapped_count,
            SUM(CASE WHEN dismissed_at IS NOT NULL THEN 1 ELSE 0 END)
              AS dismissed_count,
            SUM(CASE WHEN completed_after_at IS NOT NULL THEN 1 ELSE 0 END)
              AS completed_after_count,
            SUM(CASE
              WHEN tapped_at IS NULL
                AND dismissed_at IS NULL
                AND completed_after_at IS NULL
              THEN 1
              ELSE 0
            END) AS ignored_count
          FROM home_recommendation_events
          WHERE ${where.join(' AND ')}
          GROUP BY recommendation_type
          ORDER BY shown_count DESC, recommendation_type ASC
          ''',
          variables: variables,
          readsFrom: {_database.homeRecommendationEvents},
        )
        .get();

    return rows
        .map(HomeRecommendationTypeStats.fromRow)
        .toList(growable: false);
  }

  Future<List<HomeRecommendationEvent>> getIgnoredRecommendationsByType({
    required SmartRecommendationType recommendationType,
    DateTime? startDate,
    DateTime? endDate,
    String? userId,
  }) {
    final normalizedStart = startDate == null
        ? null
        : AppDateUtils.dateOnly(startDate);
    final normalizedEnd = endDate == null
        ? null
        : AppDateUtils.dateOnly(endDate);
    if (normalizedStart != null && normalizedEnd != null) {
      _validateRange(normalizedStart, normalizedEnd);
    }

    final query = _database.select(_database.homeRecommendationEvents)
      ..where((event) {
        var predicate =
            event.recommendationType.equals(recommendationType.value) &
            event.tappedAt.isNull() &
            event.dismissedAt.isNull() &
            event.completedAfterAt.isNull() &
            event.deletedAt.isNull();
        if (normalizedStart != null) {
          predicate =
              predicate & event.shownDate.isBiggerOrEqualValue(normalizedStart);
        }
        if (normalizedEnd != null) {
          predicate =
              predicate & event.shownDate.isSmallerOrEqualValue(normalizedEnd);
        }
        if (userId != null) {
          predicate = predicate & event.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(event) => OrderingTerm.desc(event.shownAt)]);
    return query.get();
  }

  @Deprecated('Use recordShown instead.')
  Future<String> insertRecommendationShown({
    String? id,
    String? remoteId,
    String? userId,
    DateTime? shownAt,
    DateTime? shownDate,
    required SmartRecommendationType recommendationType,
    SmartItemType? targetType,
    String? targetId,
    String? targetTitleSnapshot,
    required SmartReasonCode reasonCode,
    double? score,
    int? priorityRank,
    String? destination,
    String? sourceVersion,
    String? metadataJson,
    String? syncStatus,
  }) {
    return recordShown(
      id: id,
      remoteId: remoteId,
      userId: userId,
      shownAt: shownAt,
      shownDate: shownDate,
      recommendationType: recommendationType,
      targetType: targetType,
      targetId: targetId,
      targetTitleSnapshot: targetTitleSnapshot,
      reasonCode: reasonCode,
      score: score,
      priorityRank: priorityRank,
      destination: destination,
      sourceVersion: sourceVersion,
      metadataJson: metadataJson,
      syncStatus: syncStatus,
    );
  }

  @Deprecated('Use markTapped instead.')
  Future<bool> markRecommendationTapped(String id, {DateTime? tappedAt}) {
    return markTapped(id, tappedAt: tappedAt);
  }

  @Deprecated('Use markDismissed instead.')
  Future<bool> markRecommendationDismissed(String id, {DateTime? dismissedAt}) {
    return markDismissed(id, dismissedAt: dismissedAt);
  }

  @Deprecated('Use markCompletedAfter instead.')
  Future<bool> markRecommendationCompletedAfter(
    String id,
    DateTime completedAt,
  ) {
    return markCompletedAfter(id, completedAt);
  }

  @Deprecated('Use getRecentForTarget instead.')
  Future<List<HomeRecommendationEvent>> getRecentRecommendationsForTarget({
    required SmartItemType targetType,
    required String? targetId,
    String? userId,
    DateTime? since,
    int limit = 20,
  }) {
    return getRecentForTarget(
      targetType: targetType,
      targetId: targetId,
      userId: userId,
      since: since,
      limit: limit,
    );
  }

  @Deprecated('Use getStatsByType instead.')
  Future<List<HomeRecommendationTypeStats>> getRecommendationStatsByType({
    DateTime? startDate,
    DateTime? endDate,
    String? userId,
  }) {
    return getStatsByType(
      startDate: startDate,
      endDate: endDate,
      userId: userId,
    );
  }

  Future<bool> _writeLifecycleUpdate(
    String id, {
    Value<DateTime?> tappedAt = const Value.absent(),
    Value<DateTime?> dismissedAt = const Value.absent(),
  }) async {
    final recommendation = await _getActiveRecommendation(id);
    if (recommendation == null) {
      return false;
    }

    final updatedCount =
        await (_database.update(
          _database.homeRecommendationEvents,
        )..where((event) => event.id.equals(id))).write(
          HomeRecommendationEventsCompanion(
            tappedAt: tappedAt,
            dismissedAt: dismissedAt,
            syncStatus: Value(
              _syncStatusAfterUpdate(recommendation.syncStatus),
            ),
            updatedAt: Value(DateTime.now()),
          ),
        );
    return updatedCount > 0;
  }

  Future<HomeRecommendationEvent?> _getActiveRecommendation(String id) {
    return (_database.select(_database.homeRecommendationEvents)
          ..where((event) => event.id.equals(id) & event.deletedAt.isNull()))
        .getSingleOrNull();
  }

  String _syncStatusAfterUpdate(String current) {
    return current == SyncStatus.pendingCreate.value
        ? current
        : SyncStatus.pendingUpdate.value;
  }

  void _validateLimit(int limit) {
    if (limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'Must be greater than zero.');
    }
  }

  void _validateRange(DateTime start, DateTime end) {
    if (end.isBefore(start)) {
      throw ArgumentError.value(
        end,
        'endDate',
        'Must be on or after startDate.',
      );
    }
  }
}

class HomeRecommendationTypeStats {
  const HomeRecommendationTypeStats({
    required this.recommendationType,
    required this.shownCount,
    required this.tappedCount,
    required this.dismissedCount,
    required this.completedAfterCount,
    required this.ignoredCount,
  });

  factory HomeRecommendationTypeStats.fromRow(QueryRow row) {
    return HomeRecommendationTypeStats(
      recommendationType: row.read<String>('recommendation_type'),
      shownCount: row.read<int>('shown_count'),
      tappedCount: row.read<int>('tapped_count'),
      dismissedCount: row.read<int>('dismissed_count'),
      completedAfterCount: row.read<int>('completed_after_count'),
      ignoredCount: row.read<int>('ignored_count'),
    );
  }

  final String recommendationType;
  final int shownCount;
  final int tappedCount;
  final int dismissedCount;
  final int completedAfterCount;
  final int ignoredCount;

  double get tapRate => shownCount == 0 ? 0 : tappedCount / shownCount;

  double get completionRate =>
      shownCount == 0 ? 0 : completedAfterCount / shownCount;
}
