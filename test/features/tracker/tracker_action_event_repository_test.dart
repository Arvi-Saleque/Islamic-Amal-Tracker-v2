import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_action_event_repository.dart';

void main() {
  late AppDatabase database;
  late TrackerActionEventRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = TrackerActionEventRepository(
      database: database,
      idGenerator: IdGenerator(),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('inserts action events with normalized dates and sync state', () async {
    final actionAt = DateTime(2026, 5, 16, 23, 45);

    final id = await repository.recordAction(
      id: 'action_1',
      userId: 'user_1',
      itemType: SmartItemType.dhikr,
      itemId: 'dhikr_1',
      actionType: SmartActionType.incremented,
      actionAt: actionAt,
      relatedPrayer: 'isha',
      routineSlot: SmartRoutineSlot.afterIsha,
      valueDelta: 10,
      valueBefore: 20,
      valueAfter: 30,
      source: SmartEventSource.widget,
      metadataJson: '{"surface":"home_widget"}',
    );

    final event = await database
        .select(database.trackerActionEvents)
        .getSingle();

    expect(id, 'action_1');
    expect(event.actionDate, DateTime(2026, 5, 16));
    expect(event.valueDelta, 10);
    expect(event.source, 'widget');
    expect(event.syncStatus, SyncStatus.pendingCreate.value);
  });

  test(
    'queries action events by item, date, routine, prayer, and recency',
    () async {
      await _insertEvent(
        repository,
        id: 'amal_day_1',
        itemType: SmartItemType.amal,
        itemId: 'amal_1',
        actionType: SmartActionType.completed,
        actionAt: DateTime(2026, 5, 14, 6),
        userId: 'user_1',
        routineSlot: SmartRoutineSlot.afterFajr,
        relatedPrayer: 'fajr',
        source: SmartEventSource.smartCard,
      );
      await _insertEvent(
        repository,
        id: 'dhikr_day_2',
        itemType: SmartItemType.dhikr,
        itemId: 'dhikr_1',
        actionType: SmartActionType.incremented,
        actionAt: DateTime(2026, 5, 15, 22),
        userId: 'user_1',
        routineSlot: SmartRoutineSlot.beforeSleep,
        relatedPrayer: 'isha',
        source: SmartEventSource.widget,
      );
      await _insertEvent(
        repository,
        id: 'amal_day_3',
        itemType: SmartItemType.amal,
        itemId: 'amal_1',
        actionType: SmartActionType.completed,
        actionAt: DateTime(2026, 5, 16, 6),
        userId: 'user_1',
        routineSlot: SmartRoutineSlot.afterFajr,
        relatedPrayer: 'fajr',
        source: SmartEventSource.manual,
      );
      await _insertEvent(
        repository,
        id: 'other_user',
        itemType: SmartItemType.amal,
        itemId: 'amal_1',
        actionType: SmartActionType.completed,
        actionAt: DateTime(2026, 5, 16, 7),
        userId: 'user_2',
        routineSlot: SmartRoutineSlot.afterFajr,
        relatedPrayer: 'fajr',
        source: SmartEventSource.manual,
      );

      final itemEvents = await repository.getActionsForItem(
        itemType: SmartItemType.amal,
        itemId: 'amal_1',
        userId: 'user_1',
        startAt: DateTime(2026, 5, 3),
      );
      final dateEvents = await repository.getActionsForDateRange(
        startDate: DateTime(2026, 5, 15),
        endDate: DateTime(2026, 5, 16),
        userId: 'user_1',
      );
      final routineEvents = await repository.getActionsForRoutineSlot(
        routineSlot: SmartRoutineSlot.afterFajr,
        userId: 'user_1',
      );
      final prayerEvents = await repository.getActionsForRelatedPrayer(
        relatedPrayer: 'fajr',
        userId: 'user_1',
      );
      final recentEvents = await repository
          .watchRecentActions(userId: 'user_1', limit: 2)
          .first;

      expect(itemEvents.map((event) => event.id), ['amal_day_3', 'amal_day_1']);
      expect(dateEvents.map((event) => event.id), [
        'amal_day_3',
        'dhikr_day_2',
      ]);
      expect(routineEvents.map((event) => event.id), [
        'amal_day_3',
        'amal_day_1',
      ]);
      expect(prayerEvents.map((event) => event.id), [
        'amal_day_3',
        'amal_day_1',
      ]);
      expect(recentEvents.map((event) => event.id), [
        'amal_day_3',
        'dhikr_day_2',
      ]);
    },
  );

  test(
    'cleanup keeps pending sync events unless explicitly included',
    () async {
      await _insertEvent(
        repository,
        id: 'pending_old',
        itemType: SmartItemType.amal,
        actionType: SmartActionType.completed,
        actionAt: DateTime(2026, 4),
      );
      await _insertEvent(
        repository,
        id: 'synced_old',
        itemType: SmartItemType.amal,
        actionType: SmartActionType.completed,
        actionAt: DateTime(2026, 4),
        syncStatus: SyncStatus.synced.value,
      );
      await _insertEvent(
        repository,
        id: 'local_old',
        itemType: SmartItemType.amal,
        actionType: SmartActionType.completed,
        actionAt: DateTime(2026, 4),
        syncStatus: SyncStatus.localOnly.value,
      );
      await _insertEvent(
        repository,
        id: 'synced_recent',
        itemType: SmartItemType.amal,
        actionType: SmartActionType.completed,
        actionAt: DateTime(2026, 5, 20),
        syncStatus: SyncStatus.synced.value,
      );

      final firstDeleteCount = await repository.deleteOldActionEventsOlderThan(
        DateTime(2026, 5),
      );
      final secondDeleteCount = await repository.deleteOldActionEventsOlderThan(
        DateTime(2026, 5),
        includePendingSync: true,
      );
      final remainingEvents = await database
          .select(database.trackerActionEvents)
          .get();

      expect(firstDeleteCount, 2);
      expect(secondDeleteCount, 1);
      expect(remainingEvents.map((event) => event.id), ['synced_recent']);
    },
  );
}

Future<void> _insertEvent(
  TrackerActionEventRepository repository, {
  required String id,
  required SmartItemType itemType,
  String? itemId,
  required SmartActionType actionType,
  required DateTime actionAt,
  String? userId,
  SmartRoutineSlot? routineSlot,
  String? relatedPrayer,
  SmartEventSource? source,
  String? syncStatus,
}) {
  return repository.recordAction(
    id: id,
    itemType: itemType,
    itemId: itemId,
    actionType: actionType,
    actionAt: actionAt,
    userId: userId,
    routineSlot: routineSlot,
    relatedPrayer: relatedPrayer,
    source: source,
    syncStatus: syncStatus,
  );
}
