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
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';

import '../../helpers/prayer_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late PrayerRepository prayers;
  late KazaRepository kaza;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    prayers = buildTestPrayerRepository(database: database);
    kaza = KazaRepository(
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

  Future<PrayerLog> dhuhrOf(DateTime date) async =>
      (await prayers.getPrayerLogsForDate(
        date,
      )).singleWhere((log) => log.prayerName == PrayerName.dhuhr.value);

  Future<KazaTracker> trackerOf(PrayerName prayer) async =>
      (await database.select(database.kazaTrackers).get()).singleWhere(
        (tracker) => tracker.prayerName == prayer.value,
      );

  group('P4: switching Jumu\'ah tracking keeps what was marked', () {
    test('a Dhuhr made up as kaza is not turned into a missed Jumu\'ah', () {
      final log = _log(fardStatus: FardStatus.kaza.value);
      expect(
        jumuahStatusForMarkedDhuhr(log),
        JumuahStatus.prayedDhuhrInstead.value,
      );
      expect(
        jumuahStatusForMarkedDhuhr(_log(fardStatus: FardStatus.missed.value)),
        JumuahStatus.missed.value,
      );
      expect(
        jumuahStatusForMarkedDhuhr(_log(fardStatus: FardStatus.excused.value)),
        JumuahStatus.excused.value,
      );
    });

    test('turning tracking off maps Jumu\'ah back to Dhuhr', () async {
      final friday = DateTime(2026, 5, 15);
      await prayers.ensurePrayerLogsForDate(
        friday,
        jumuahTrackingEnabled: true,
      );
      await prayers.updateJumuahStatus(
        prayerLogId: (await dhuhrOf(friday)).id,
        status: JumuahStatus.prayedJumuah,
      );

      await prayers.ensurePrayerLogsForDate(friday);

      final dhuhr = await dhuhrOf(friday);
      expect(dhuhr.isJumuah, isFalse);
      expect(dhuhr.fardStatus, FardStatus.prayed.value);
      expect(dhuhr.punctualityStatus, PunctualityStatus.onTime.value);
      expect(dhuhr.jamaatStatus, JamaatStatus.congregation.value);
    });

    test('a Dhuhr prayed instead of Jumu\'ah comes back as alone', () async {
      final friday = DateTime(2026, 5, 15);
      await prayers.ensurePrayerLogsForDate(
        friday,
        jumuahTrackingEnabled: true,
      );
      await prayers.updateJumuahStatus(
        prayerLogId: (await dhuhrOf(friday)).id,
        status: JumuahStatus.prayedDhuhrInstead,
      );

      await prayers.ensurePrayerLogsForDate(friday);

      final dhuhr = await dhuhrOf(friday);
      expect(dhuhr.fardStatus, FardStatus.prayed.value);
      expect(dhuhr.jamaatStatus, JamaatStatus.alone.value);
    });
  });

  group('P3, P5, P8: the month-end move into the kaza balance', () {
    test('days still editable wait until they leave the 7-day window', () {
      // 3 Oct: 27–30 Sep can still be edited.
      expect(
        monthEndSweepCutoff(DateTime(2026, 10, 3, 9)),
        DateTime(2026, 9, 27),
      );
      // 10 Oct: all of September is final.
      expect(
        monthEndSweepCutoff(DateTime(2026, 10, 10, 9)),
        DateTime(2026, 10),
      );
      expect(monthEndSweepCutoff(DateTime(2026, 10, 7)), DateTime(2026, 10));
    });

    test('a missed Jumu\'ah becomes a Dhuhr kaza', () async {
      final friday = DateTime(2026, 9, 11);
      await prayers.ensurePrayerLogsForDate(
        friday,
        jumuahTrackingEnabled: true,
      );
      await prayers.updateJumuahStatus(
        prayerLogId: (await dhuhrOf(friday)).id,
        status: JumuahStatus.missed,
      );

      await kaza.ensureKazaTrackersExist();

      expect((await trackerOf(PrayerName.dhuhr)).pendingCount, 1);
      expect((await dhuhrOf(friday)).isArchived, isTrue);
    });

    test('a deleted prayer row is not counted', () async {
      final day = DateTime(2026, 9, 10);
      await prayers.ensurePrayerLogsForDate(day);
      final fajr = (await prayers.getPrayerLogsForDate(
        day,
      )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);
      await prayers.updateFardStatus(
        prayerLogId: fajr.id,
        fardStatus: FardStatus.missed,
      );
      await (database.update(
        database.prayerLogs,
      )..where((row) => row.id.equals(fajr.id))).write(
        PrayerLogsCompanion(deletedAt: Value(DateTime.utc(2026, 9, 12))),
      );

      await kaza.ensureKazaTrackersExist();

      expect((await trackerOf(PrayerName.fajr)).pendingCount, 0);
    });
  });
}

PrayerLog _log({required String fardStatus}) => PrayerLog(
  id: 'log',
  remoteId: 'remote',
  prayerDate: DateTime(2026, 5, 15),
  prayerName: PrayerName.dhuhr.value,
  fardRakat: 4,
  fardStatus: fardStatus,
  punctualityStatus: PunctualityStatus.notApplicable.value,
  jamaatStatus: JamaatStatus.notApplicable.value,
  sunnahBeforeRakat: 4,
  sunnahBeforeStatus: SunnahStatus.notMarked.value,
  sunnahAfterRakat: 2,
  sunnahAfterStatus: SunnahStatus.notMarked.value,
  witrRakat: 0,
  witrStatus: WitrStatus.notApplicable.value,
  isJumuah: false,
  jumuahStatus: JumuahStatus.notMarked.value,
  isArchived: false,
  syncStatus: SyncRecordStatuses.synced,
  createdAt: DateTime.utc(2026, 5, 15),
  updatedAt: DateTime.utc(2026, 5, 15),
  version: 1,
);
