import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/amal_challenge_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_amal_set.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/utils/dhikr_tap_target.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Without the routine's day view (no prayer times yet, e.g. right after a
/// fresh install) a "+" on a dhikr with its own count per time used to go
/// to the day alone: 14/14 with only Fajr's 7 in a time, and the Maghrib
/// session could then add nothing (the owner's video, 2026-12-07).
void main() {
  test('no day view: a timed dhikr counts into its first time with room, '
      'never the day alone', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
    final tracker = buildTestTrackerRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    final settings = SettingsRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    await database.seedInitialData();
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    await AmalChallengeService(
      tracker: tracker,
      amalSet: RoutineAmalSetService(tracker),
      settings: settings,
    ).join(AppLocalizationsBn(), niyamahChallenge, day);
    final items = await tracker.getItems(TrackerSection.dhikr);
    final hasbi = items.firstWhere((item) => item.title.contains('হাসবি'));
    final fajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);
    final maghrib = RoutineTimeKey.builtin(RoutineSlot.afterMaghrib);

    Future<DhikrLog?> log() => (database.select(
      database.dhikrLogs,
    )..where((l) => l.trackerItemId.equals(hasbi.id))).getSingleOrNull();

    Future<DhikrTapTarget> target() async => dhikrTapTargetFor(
      item: hasbi,
      log: await log(),
      view: null,
      date: day,
      now: now,
    );

    // Like the dashboard's "+": count where the target says, 14 times.
    for (var i = 0; i < 14; i++) {
      final where = await target();
      expect(where.isDay, isFalse, reason: 'tap ${i + 1}');
      expect(where.slot, i < 7 ? fajr : maghrib, reason: 'tap ${i + 1}');
      await tracker.addDhikrCount(
        trackerItemId: hasbi.id,
        date: day,
        amount: 1,
        targetCount: 14,
        routineSlot: where.slot,
      );
    }
    final done = DhikrLogCounts.of(await log());
    expect(done.completedCount, 14);
    expect(done.sessionCounts[fajr.value], 7);
    expect(done.sessionCounts[maghrib.value], 7);
    expect((await target()).blocked, DhikrTapBlock.allDone);

    // A dhikr without per-time counts still counts for the day.
    final astaghfir = items.firstWhere((item) => item.routineSlot == null);
    expect(
      dhikrTapTargetFor(
        item: astaghfir,
        log: null,
        view: null,
        date: day,
        now: now,
      ).isDay,
      isTrue,
    );
  });

  test('counts made for the day alone go to the next time that counts '
      '(Maghrib could not count after 7 + 7 on 2026-12-07)', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
    final tracker = buildTestTrackerRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    final settings = SettingsRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    await database.seedInitialData();
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    await AmalChallengeService(
      tracker: tracker,
      amalSet: RoutineAmalSetService(tracker),
      settings: settings,
    ).join(AppLocalizationsBn(), niyamahChallenge, day);
    final hasbi = (await tracker.getItems(
      TrackerSection.dhikr,
    )).firstWhere((item) => item.title.contains('হাসবি'));
    final fajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);
    final maghrib = RoutineTimeKey.builtin(RoutineSlot.afterMaghrib);
    Future<DhikrLogCounts> counts() async => DhikrLogCounts.of(
      await (database.select(
        database.dhikrLogs,
      )..where((l) => l.trackerItemId.equals(hasbi.id))).getSingleOrNull(),
    );

    // The phone's data that day: Fajr 7, and 7 more for the day alone.
    await tracker.addDhikrCount(
      trackerItemId: hasbi.id,
      date: day,
      amount: 7,
      targetCount: 14,
      routineSlot: fajr,
    );
    await tracker.addDhikrCount(
      trackerItemId: hasbi.id,
      date: day,
      amount: 7,
      targetCount: 14,
    );
    var now0 = await counts();
    expect(now0.completedCount, 14);
    expect(now0.sessionCounts[maghrib.value], isNull);

    // The Maghrib session counts 7: Maghrib gets them, the day stays 14.
    for (var i = 0; i < 7; i++) {
      await tracker.addDhikrCount(
        trackerItemId: hasbi.id,
        date: day,
        amount: 1,
        targetCount: 14,
        routineSlot: maghrib,
      );
    }
    now0 = await counts();
    expect(now0.sessionCounts[fajr.value], 7);
    expect(now0.sessionCounts[maghrib.value], 7);
    expect(now0.completedCount, 14);
  });
}
