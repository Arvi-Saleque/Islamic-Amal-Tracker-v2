import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../../smart/data/smart_event_types.dart';

final habitInsightCacheRepositoryProvider =
    Provider<HabitInsightCacheRepository>((ref) {
      return HabitInsightCacheRepository(
        database: ref.watch(appDatabaseProvider),
        idGenerator: ref.watch(idGeneratorProvider),
      );
    });

class HabitInsightCacheRepository {
  HabitInsightCacheRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
  }) : _database = database,
       _idGenerator = idGenerator;

  final AppDatabase _database;
  final IdGenerator _idGenerator;

  Future<String> upsertInsight({
    String? id,
    String? remoteId,
    String? userId,
    required String insightType,
    SmartItemType? targetType,
    String? targetId,
    String? targetTitleSnapshot,
    required DateTime calculatedForDate,
    required String window,
    String? relatedPrayer,
    SmartRoutineSlot? routineSlot,
    double? confidence,
    double? score,
    int? countValue,
    double? rateValue,
    DateTime? lastOccurredAt,
    String? metadataJson,
    String? syncStatus,
    DateTime? expiresAt,
  }) async {
    _validateUnitInterval(confidence, 'confidence');
    final resolvedId = id ?? _idGenerator.newId();
    final normalizedDate = AppDateUtils.dateOnly(calculatedForDate);
    final now = DateTime.now();
    final existing = await (_database.select(
      _database.habitInsightCache,
    )..where((insight) => insight.id.equals(resolvedId))).getSingleOrNull();

    await _database
        .into(_database.habitInsightCache)
        .insertOnConflictUpdate(
          HabitInsightCacheCompanion.insert(
            id: resolvedId,
            remoteId: remoteId == null && existing == null
                ? const Value.absent()
                : Value(remoteId ?? existing!.remoteId),
            userId: Value(userId ?? existing?.userId),
            insightType: insightType,
            targetType: Value(targetType?.value),
            targetId: Value(targetId),
            targetTitleSnapshot: Value(targetTitleSnapshot),
            calculatedForDate: normalizedDate,
            window: window,
            relatedPrayer: Value(relatedPrayer),
            routineSlot: Value(routineSlot?.value),
            confidence: Value(confidence),
            score: Value(score),
            countValue: Value(countValue),
            rateValue: Value(rateValue),
            lastOccurredAt: Value(lastOccurredAt),
            metadataJson: Value(metadataJson),
            expiresAt: Value(expiresAt),
            syncStatus: Value(
              syncStatus ?? _syncStatusForUpsert(existing?.syncStatus),
            ),
            createdAt: Value(existing?.createdAt ?? now),
            updatedAt: Value(now),
          ),
        );

    return resolvedId;
  }

  Future<List<HabitInsightCacheData>> getInsightsForDate({
    required DateTime date,
    String? userId,
  }) {
    final normalizedDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.habitInsightCache)
      ..where((insight) {
        var predicate =
            insight.calculatedForDate.equals(normalizedDate) &
            insight.deletedAt.isNull();
        if (userId != null) {
          predicate = predicate & insight.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(insight) => OrderingTerm.desc(insight.updatedAt)]);
    return query.get();
  }

  Future<List<HabitInsightCacheData>> getInsightsByType({
    required String insightType,
    String? userId,
  }) {
    final query = _database.select(_database.habitInsightCache)
      ..where((insight) {
        var predicate =
            insight.insightType.equals(insightType) &
            insight.deletedAt.isNull();
        if (userId != null) {
          predicate = predicate & insight.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(insight) => OrderingTerm.desc(insight.calculatedForDate)]);
    return query.get();
  }

  Future<List<HabitInsightCacheData>> getInsightsForTarget({
    required SmartItemType? targetType,
    required String? targetId,
    String? userId,
  }) {
    final query = _database.select(_database.habitInsightCache)
      ..where((insight) {
        var predicate = insight.deletedAt.isNull();
        predicate =
            predicate &
            (targetType == null
                ? insight.targetType.isNull()
                : insight.targetType.equals(targetType.value));
        predicate =
            predicate &
            (targetId == null
                ? insight.targetId.isNull()
                : insight.targetId.equals(targetId));
        if (userId != null) {
          predicate = predicate & insight.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(insight) => OrderingTerm.desc(insight.calculatedForDate)]);
    return query.get();
  }

  Future<List<HabitInsightCacheData>> getValidInsights({
    DateTime? validAt,
    DateTime? calculatedForDate,
    String? userId,
  }) {
    final resolvedValidAt = validAt ?? DateTime.now();
    final normalizedDate = calculatedForDate == null
        ? null
        : AppDateUtils.dateOnly(calculatedForDate);
    final query = _database.select(_database.habitInsightCache)
      ..where((insight) {
        var predicate =
            insight.deletedAt.isNull() &
            (insight.expiresAt.isNull() |
                insight.expiresAt.isBiggerThanValue(resolvedValidAt));
        if (normalizedDate != null) {
          predicate =
              predicate & insight.calculatedForDate.equals(normalizedDate);
        }
        if (userId != null) {
          predicate = predicate & insight.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(insight) => OrderingTerm.desc(insight.updatedAt)]);
    return query.get();
  }

  Future<int> deleteExpiredInsights({DateTime? expiredAt, String? userId}) {
    final resolvedExpiredAt = expiredAt ?? DateTime.now();
    return (_database.delete(_database.habitInsightCache)..where((insight) {
          var predicate =
              insight.expiresAt.isNotNull() &
              insight.expiresAt.isSmallerOrEqualValue(resolvedExpiredAt);
          if (userId != null) {
            predicate = predicate & insight.userId.equals(userId);
          }
          return predicate;
        }))
        .go();
  }

  Future<int> clearInsightsForDate({required DateTime date, String? userId}) {
    final normalizedDate = AppDateUtils.dateOnly(date);
    return (_database.delete(_database.habitInsightCache)..where((insight) {
          var predicate = insight.calculatedForDate.equals(normalizedDate);
          if (userId != null) {
            predicate = predicate & insight.userId.equals(userId);
          }
          return predicate;
        }))
        .go();
  }

  String _syncStatusForUpsert(String? current) {
    if (current == null || current == SyncStatus.localOnly.value) {
      return SyncStatus.pendingCreate.value;
    }
    if (current == SyncStatus.pendingCreate.value) {
      return current;
    }
    return SyncStatus.pendingUpdate.value;
  }

  void _validateUnitInterval(double? value, String name) {
    if (value != null && (value < 0 || value > 1)) {
      throw ArgumentError.value(value, name, 'Must be between 0.0 and 1.0.');
    }
  }
}
