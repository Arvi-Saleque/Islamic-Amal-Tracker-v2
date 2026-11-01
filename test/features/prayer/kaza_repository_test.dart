import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/kaza_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';

void main() {
  late AppDatabase database;
  late KazaRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = KazaRepository(
      database: database,
      idGenerator: IdGenerator(),
      deviceIdService: SyncDeviceIdService(
        SyncMetadataDao(database),
        localStore: MemorySyncDeviceIdLocalStore(),
      ),
    );
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  test('ensureKazaTrackersExist seeds one row per fixed prayer', () async {
    await repository.ensureKazaTrackersExist();

    final trackers = await database.select(database.kazaTrackers).get();
    expect(trackers, hasLength(5));

    final names = trackers.map((t) => t.prayerName).toSet();
    expect(
      names,
      containsAll([
        PrayerName.fajr.value,
        PrayerName.dhuhr.value,
        PrayerName.asr.value,
        PrayerName.maghrib.value,
        PrayerName.isha.value,
      ]),
    );
  });

  test('ensureKazaTrackersExist is idempotent', () async {
    await repository.ensureKazaTrackersExist();
    await repository.ensureKazaTrackersExist();

    final trackers = await database.select(database.kazaTrackers).get();
    expect(trackers, hasLength(5));
  });

  test(
    'first Kaza bootstrap transfers old missed prayers before archiving them',
    () async {
      // A day the month-end sweep takes on any date: before its cutoff. The
      // last day of the previous month is still editable on days 1-6 of a
      // month, so it waits there (by design) and must not be used here.
      final cutoff = monthEndSweepCutoff(DateTime.now());
      final oldDate = DateTime(cutoff.year, cutoff.month, cutoff.day - 1);
      final createdAt = DateTime.now().toUtc();

      await database
          .into(database.prayerLogs)
          .insert(
            PrayerLogsCompanion.insert(
              id: 'old_missed_fajr_before_kaza_bootstrap',
              prayerDate: oldDate,
              prayerName: PrayerName.fajr.value,
              fardRakat: 2,
              fardStatus: Value(FardStatus.missed.value),
              createdAt: Value(createdAt),
              updatedAt: Value(createdAt),
            ),
          );

      expect(await database.select(database.kazaTrackers).get(), isEmpty);

      await repository.ensureKazaTrackersExist();

      final fajrTracker = (await database.select(database.kazaTrackers).get())
          .singleWhere(
            (tracker) => tracker.prayerName == PrayerName.fajr.value,
          );

      final oldPrayerLog =
          await (database.select(database.prayerLogs)..where(
                (log) => log.id.equals('old_missed_fajr_before_kaza_bootstrap'),
              ))
              .getSingle();

      expect(fajrTracker.pendingCount, 1);
      expect(oldPrayerLog.isArchived, isTrue);
    },
  );

  test('setPendingCount updates the pending count', () async {
    await repository.ensureKazaTrackersExist();
    await repository.setPendingCount(
      prayerName: PrayerName.fajr.value,
      count: 42,
    );

    final tracker = await (database.select(
      database.kazaTrackers,
    )..where((t) => t.prayerName.equals(PrayerName.fajr.value))).getSingle();

    expect(tracker.pendingCount, 42);
  });

  test('setPendingCount clamps negative input to 0', () async {
    await repository.ensureKazaTrackersExist();
    await repository.setPendingCount(
      prayerName: PrayerName.fajr.value,
      count: -5,
    );

    final tracker = await (database.select(
      database.kazaTrackers,
    )..where((t) => t.prayerName.equals(PrayerName.fajr.value))).getSingle();

    expect(tracker.pendingCount, 0);
  });

  test('setDailyTarget stores daily target', () async {
    await repository.ensureKazaTrackersExist();
    await repository.setDailyTarget(
      prayerName: PrayerName.dhuhr.value,
      dailyTarget: 3,
    );

    final tracker = await (database.select(
      database.kazaTrackers,
    )..where((t) => t.prayerName.equals(PrayerName.dhuhr.value))).getSingle();

    expect(tracker.dailyTarget, 3);
  });

  test('setDailyTarget clears target when set to 0 or null', () async {
    await repository.ensureKazaTrackersExist();
    await repository.setDailyTarget(
      prayerName: PrayerName.dhuhr.value,
      dailyTarget: 0,
    );

    final tracker = await (database.select(
      database.kazaTrackers,
    )..where((t) => t.prayerName.equals(PrayerName.dhuhr.value))).getSingle();

    expect(tracker.dailyTarget, isNull);
  });

  test('incrementKaza creates a log entry and reduces pendingCount', () async {
    final date = DateTime(2026, 5, 16);
    await repository.ensureKazaTrackersExist();
    await repository.setPendingCount(
      prayerName: PrayerName.fajr.value,
      count: 10,
    );

    await repository.incrementKaza(
      prayerName: PrayerName.fajr.value,
      date: date,
    );

    final logs = await (database.select(
      database.kazaLogs,
    )..where((l) => l.prayerName.equals(PrayerName.fajr.value))).get();

    expect(logs, hasLength(1));
    expect(logs.first.count, 1);

    final tracker = await (database.select(
      database.kazaTrackers,
    )..where((t) => t.prayerName.equals(PrayerName.fajr.value))).getSingle();

    expect(tracker.pendingCount, 9);
    expect(tracker.completedCount, 1);
  });

  test('incrementKaza accumulates on the same date', () async {
    final date = DateTime(2026, 5, 16);
    await repository.ensureKazaTrackersExist();
    await repository.setPendingCount(
      prayerName: PrayerName.fajr.value,
      count: 20,
    );

    await repository.incrementKaza(
      prayerName: PrayerName.fajr.value,
      date: date,
    );
    await repository.incrementKaza(
      prayerName: PrayerName.fajr.value,
      date: date,
    );

    final logs = await (database.select(
      database.kazaLogs,
    )..where((l) => l.prayerName.equals(PrayerName.fajr.value))).get();

    expect(logs, hasLength(1));
    expect(logs.first.count, 2);

    final tracker = await (database.select(
      database.kazaTrackers,
    )..where((t) => t.prayerName.equals(PrayerName.fajr.value))).getSingle();

    expect(tracker.pendingCount, 18);
    expect(tracker.completedCount, 2);
  });

  test(
    'incrementKaza cannot record more completions than the pending backlog',
    () async {
      final date = DateTime(2026, 5, 16);

      await repository.ensureKazaTrackersExist();
      await repository.setPendingCount(
        prayerName: PrayerName.fajr.value,
        count: 1,
      );

      await repository.incrementKaza(
        prayerName: PrayerName.fajr.value,
        date: date,
      );
      await repository.incrementKaza(
        prayerName: PrayerName.fajr.value,
        date: date,
      );

      final logs = await (database.select(
        database.kazaLogs,
      )..where((item) => item.prayerName.equals(PrayerName.fajr.value))).get();

      final log = logs.singleWhere((item) => item.logDate == date);

      final tracker =
          await (database.select(
                database.kazaTrackers,
              )..where((item) => item.prayerName.equals(PrayerName.fajr.value)))
              .getSingle();

      expect(log.count, 1);
      expect(tracker.pendingCount, 0);
      expect(tracker.completedCount, 1);
    },
  );

  test('decrementKaza undoes an increment and restores pendingCount', () async {
    final date = DateTime(2026, 5, 16);
    await repository.ensureKazaTrackersExist();
    await repository.setPendingCount(
      prayerName: PrayerName.asr.value,
      count: 10,
    );

    await repository.incrementKaza(
      prayerName: PrayerName.asr.value,
      date: date,
    );
    await repository.decrementKaza(
      prayerName: PrayerName.asr.value,
      date: date,
    );

    final logs = await (database.select(
      database.kazaLogs,
    )..where((l) => l.prayerName.equals(PrayerName.asr.value))).get();

    expect(logs.first.count, 0);

    final tracker = await (database.select(
      database.kazaTrackers,
    )..where((t) => t.prayerName.equals(PrayerName.asr.value))).getSingle();

    expect(tracker.pendingCount, 10);
    expect(tracker.completedCount, 0);
  });

  test('decrementKaza is a no-op when count is already 0', () async {
    final date = DateTime(2026, 5, 16);
    await repository.ensureKazaTrackersExist();
    await repository.setPendingCount(
      prayerName: PrayerName.isha.value,
      count: 5,
    );

    await repository.decrementKaza(
      prayerName: PrayerName.isha.value,
      date: date,
    );

    final tracker = await (database.select(
      database.kazaTrackers,
    )..where((t) => t.prayerName.equals(PrayerName.isha.value))).getSingle();

    expect(tracker.pendingCount, 5);
    expect(tracker.completedCount, 0);
  });

  test('records kaza backlog adjustment, completion, and undo once', () async {
    final date = DateTime(2026, 5, 16);
    await repository.ensureKazaTrackersExist();

    await repository.setPendingCount(
      prayerName: PrayerName.fajr.value,
      count: 2,
    );
    await repository.setPendingCount(
      prayerName: PrayerName.fajr.value,
      count: 2,
    );
    await repository.incrementKaza(
      prayerName: PrayerName.fajr.value,
      date: date,
    );
    await repository.decrementKaza(
      prayerName: PrayerName.fajr.value,
      date: date,
    );

    final events = await database.select(database.trackerActionEvents).get();

    expect(events.map((event) => event.actionType), [
      SmartActionType.incremented.value,
      SmartActionType.completed.value,
      SmartActionType.uncompleted.value,
    ]);
    expect(
      events.every((event) => event.itemType == SmartItemType.kaza.value),
      isTrue,
    );
    expect(
      events.every((event) => event.relatedPrayer == PrayerName.fajr.value),
      isTrue,
    );
  });

  test('computeDaysEstimate returns 0 when no pending', () {
    expect(repository.computeDaysEstimate(pendingCount: 0, dailyTarget: 3), 0);
  });

  test('computeDaysEstimate returns -1 when no target', () {
    expect(
      repository.computeDaysEstimate(pendingCount: 15, dailyTarget: null),
      -1,
    );
  });

  test('computeDaysEstimate rounds up days correctly', () {
    expect(repository.computeDaysEstimate(pendingCount: 10, dailyTarget: 3), 4);
    expect(repository.computeDaysEstimate(pendingCount: 9, dailyTarget: 3), 3);
  });

  test(
    'dashboard shows missed and completed Kaza prayers for selected date',
    () async {
      final date = DateTime(2026, 5, 16);
      final now = DateTime(2026, 5, 17);

      await database
          .into(database.prayerLogs)
          .insert(
            PrayerLogsCompanion.insert(
              id: 'missed_dhuhr',
              prayerDate: date,
              prayerName: PrayerName.dhuhr.value,
              fardRakat: 4,
              fardStatus: Value(FardStatus.missed.value),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      await database
          .into(database.prayerLogs)
          .insert(
            PrayerLogsCompanion.insert(
              id: 'kaza_asr',
              prayerDate: date,
              prayerName: PrayerName.asr.value,
              fardRakat: 4,
              fardStatus: Value(FardStatus.kaza.value),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      final dashboard = await repository.watchKazaDashboard(date).first;

      expect(dashboard.selectedDateLogs, hasLength(2));
      expect(
        dashboard.selectedDateLogs.map((log) => log.prayerName),
        containsAll(<String>[PrayerName.dhuhr.value, PrayerName.asr.value]),
      );
      expect(
        dashboard.selectedDateLogs.map((log) => log.fardStatus),
        containsAll(<String>[FardStatus.missed.value, FardStatus.kaza.value]),
      );
      expect(dashboard.daily.remaining, 1);
      expect(dashboard.daily.completed, 1);
      expect(dashboard.lifetime.totalMissed, 2);
    },
  );
}
