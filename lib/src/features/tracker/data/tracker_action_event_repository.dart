import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../../smart/data/smart_event_types.dart';

final trackerActionEventRepositoryProvider =
    Provider<TrackerActionEventRepository>((ref) {
      return TrackerActionEventRepository(
        database: ref.watch(appDatabaseProvider),
        idGenerator: ref.watch(idGeneratorProvider),
      );
    });

class TrackerActionEventRepository {
  TrackerActionEventRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
  }) : _database = database,
       _idGenerator = idGenerator;

  final AppDatabase _database;
  final IdGenerator _idGenerator;

  Future<String> recordAction({
    String? id,
    String? remoteId,
    String? userId,
    required SmartItemType itemType,
    String? itemId,
    required SmartActionType actionType,
    DateTime? actionAt,
    DateTime? actionDate,
    String? relatedPrayer,
    SmartRoutineSlot? routineSlot,
    double? valueDelta,
    double? valueBefore,
    double? valueAfter,
    SmartEventSource? source,
    String? metadataJson,
    String? syncStatus,
  }) async {
    final resolvedId = id ?? _idGenerator.newId();
    final resolvedActionAt = actionAt ?? DateTime.now();
    final resolvedActionDate = AppDateUtils.dateOnly(
      actionDate ?? resolvedActionAt,
    );
    final now = DateTime.now();

    await _database
        .into(_database.trackerActionEvents)
        .insert(
          TrackerActionEventsCompanion.insert(
            id: resolvedId,
            remoteId: remoteId == null ? const Value.absent() : Value(remoteId),
            userId: Value(userId),
            itemType: itemType.value,
            itemId: Value(itemId),
            actionType: actionType.value,
            actionAt: resolvedActionAt,
            actionDate: resolvedActionDate,
            relatedPrayer: Value(relatedPrayer),
            routineSlot: Value(routineSlot?.value),
            valueDelta: Value(valueDelta),
            valueBefore: Value(valueBefore),
            valueAfter: Value(valueAfter),
            source: Value(source?.value),
            metadataJson: Value(metadataJson),
            syncStatus: Value(syncStatus ?? SyncStatus.pendingCreate.value),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    return resolvedId;
  }

  Future<List<TrackerActionEvent>> getActionsForItem({
    required SmartItemType itemType,
    required String? itemId,
    DateTime? startAt,
    DateTime? endAt,
    String? userId,
    int? limit,
  }) {
    _validateLimit(limit);
    final query = _database.select(_database.trackerActionEvents)
      ..where((event) {
        var predicate =
            event.itemType.equals(itemType.value) & event.deletedAt.isNull();
        predicate =
            predicate &
            (itemId == null
                ? event.itemId.isNull()
                : event.itemId.equals(itemId));
        if (startAt != null) {
          predicate = predicate & event.actionAt.isBiggerOrEqualValue(startAt);
        }
        if (endAt != null) {
          predicate = predicate & event.actionAt.isSmallerOrEqualValue(endAt);
        }
        if (userId != null) {
          predicate = predicate & event.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(event) => OrderingTerm.desc(event.actionAt)]);
    if (limit != null) {
      query.limit(limit);
    }
    return query.get();
  }

  Future<List<TrackerActionEvent>> getActionsForDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) {
    final normalizedStart = AppDateUtils.dateOnly(startDate);
    final normalizedEnd = AppDateUtils.dateOnly(endDate);
    _validateRange(normalizedStart, normalizedEnd);

    final query = _database.select(_database.trackerActionEvents)
      ..where((event) {
        var predicate =
            event.actionDate.isBiggerOrEqualValue(normalizedStart) &
            event.actionDate.isSmallerOrEqualValue(normalizedEnd) &
            event.deletedAt.isNull();
        if (userId != null) {
          predicate = predicate & event.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(event) => OrderingTerm.desc(event.actionAt)]);
    return query.get();
  }

  Future<List<TrackerActionEvent>> getActionsForRoutineSlot({
    required SmartRoutineSlot routineSlot,
    DateTime? startAt,
    DateTime? endAt,
    String? userId,
  }) {
    final query = _database.select(_database.trackerActionEvents)
      ..where((event) {
        var predicate =
            event.routineSlot.equals(routineSlot.value) &
            event.deletedAt.isNull();
        if (startAt != null) {
          predicate = predicate & event.actionAt.isBiggerOrEqualValue(startAt);
        }
        if (endAt != null) {
          predicate = predicate & event.actionAt.isSmallerOrEqualValue(endAt);
        }
        if (userId != null) {
          predicate = predicate & event.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(event) => OrderingTerm.desc(event.actionAt)]);
    return query.get();
  }

  Future<List<TrackerActionEvent>> getActionsForRelatedPrayer({
    required String relatedPrayer,
    DateTime? startAt,
    DateTime? endAt,
    String? userId,
  }) {
    final query = _database.select(_database.trackerActionEvents)
      ..where((event) {
        var predicate =
            event.relatedPrayer.equals(relatedPrayer) &
            event.deletedAt.isNull();
        if (startAt != null) {
          predicate = predicate & event.actionAt.isBiggerOrEqualValue(startAt);
        }
        if (endAt != null) {
          predicate = predicate & event.actionAt.isSmallerOrEqualValue(endAt);
        }
        if (userId != null) {
          predicate = predicate & event.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(event) => OrderingTerm.desc(event.actionAt)]);
    return query.get();
  }

  Stream<List<TrackerActionEvent>> watchRecentActions({
    int limit = 100,
    DateTime? since,
    String? userId,
  }) {
    _validateLimit(limit);
    final query = _database.select(_database.trackerActionEvents)
      ..where((event) {
        var predicate = event.deletedAt.isNull();
        if (since != null) {
          predicate = predicate & event.actionAt.isBiggerOrEqualValue(since);
        }
        if (userId != null) {
          predicate = predicate & event.userId.equals(userId);
        }
        return predicate;
      })
      ..orderBy([(event) => OrderingTerm.desc(event.actionAt)])
      ..limit(limit);
    return query.watch();
  }

  Future<int> deleteOldActionEventsOlderThan(
    DateTime cutoff, {
    String? userId,
    bool includePendingSync = false,
  }) {
    return (_database.delete(_database.trackerActionEvents)..where((event) {
          var predicate = event.actionAt.isSmallerThanValue(cutoff);
          if (!includePendingSync) {
            predicate =
                predicate &
                event.syncStatus.isIn([
                  SyncStatus.localOnly.value,
                  SyncStatus.synced.value,
                ]);
          }
          if (userId != null) {
            predicate = predicate & event.userId.equals(userId);
          }
          return predicate;
        }))
        .go();
  }

  @Deprecated('Use recordAction instead.')
  Future<String> insertActionEvent({
    String? id,
    String? remoteId,
    String? userId,
    required SmartItemType itemType,
    String? itemId,
    required SmartActionType actionType,
    DateTime? actionAt,
    DateTime? actionDate,
    String? relatedPrayer,
    SmartRoutineSlot? routineSlot,
    double? valueDelta,
    double? valueBefore,
    double? valueAfter,
    SmartEventSource? source,
    String? metadataJson,
    String? syncStatus,
  }) {
    return recordAction(
      id: id,
      remoteId: remoteId,
      userId: userId,
      itemType: itemType,
      itemId: itemId,
      actionType: actionType,
      actionAt: actionAt,
      actionDate: actionDate,
      relatedPrayer: relatedPrayer,
      routineSlot: routineSlot,
      valueDelta: valueDelta,
      valueBefore: valueBefore,
      valueAfter: valueAfter,
      source: source,
      metadataJson: metadataJson,
      syncStatus: syncStatus,
    );
  }

  @Deprecated('Use getActionsForItem instead.')
  Future<List<TrackerActionEvent>> getEventsForItem({
    required SmartItemType itemType,
    required String? itemId,
    DateTime? startAt,
    DateTime? endAt,
    String? userId,
    int? limit,
  }) {
    return getActionsForItem(
      itemType: itemType,
      itemId: itemId,
      startAt: startAt,
      endAt: endAt,
      userId: userId,
      limit: limit,
    );
  }

  @Deprecated('Use getActionsForDateRange instead.')
  Future<List<TrackerActionEvent>> getEventsByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) {
    return getActionsForDateRange(
      startDate: startDate,
      endDate: endDate,
      userId: userId,
    );
  }

  @Deprecated('Use getActionsForRoutineSlot instead.')
  Future<List<TrackerActionEvent>> getEventsByRoutineSlot({
    required SmartRoutineSlot routineSlot,
    DateTime? startAt,
    DateTime? endAt,
    String? userId,
  }) {
    return getActionsForRoutineSlot(
      routineSlot: routineSlot,
      startAt: startAt,
      endAt: endAt,
      userId: userId,
    );
  }

  @Deprecated('Use getActionsForRelatedPrayer instead.')
  Future<List<TrackerActionEvent>> getEventsByRelatedPrayer({
    required String relatedPrayer,
    DateTime? startAt,
    DateTime? endAt,
    String? userId,
  }) {
    return getActionsForRelatedPrayer(
      relatedPrayer: relatedPrayer,
      startAt: startAt,
      endAt: endAt,
      userId: userId,
    );
  }

  @Deprecated('Use watchRecentActions instead.')
  Stream<List<TrackerActionEvent>> watchRecentActionEvents({
    int limit = 100,
    DateTime? since,
    String? userId,
  }) {
    return watchRecentActions(limit: limit, since: since, userId: userId);
  }

  void _validateLimit(int? limit) {
    if (limit != null && limit <= 0) {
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
