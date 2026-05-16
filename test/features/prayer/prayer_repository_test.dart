import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';

void main() {
  late AppDatabase database;
  late PrayerRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = PrayerRepository(
      database: database,
      idGenerator: IdGenerator(),
    );
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  test('creates one prayer log per fixed prayer for a date', () async {
    final date = DateTime(2026, 5, 16);

    await repository.ensurePrayerLogsForDate(date);
    await repository.ensurePrayerLogsForDate(date);

    final logs = await repository.getPrayerLogsForDate(date);
    final isha = logs.singleWhere(
      (log) => log.prayerName == PrayerName.isha.value,
    );

    expect(logs, hasLength(5));
    expect(isha.witrRakat, 3);
    expect(isha.witrStatus, WitrStatus.notMarked.value);
  });

  test(
    'updates fard status while keeping late within time countable',
    () async {
      final date = DateTime(2026, 5, 16);

      await repository.ensurePrayerLogsForDate(date);
      final dhuhr = (await repository.getPrayerLogsForDate(
        date,
      )).singleWhere((log) => log.prayerName == PrayerName.dhuhr.value);

      await repository.updateFardStatus(
        prayerLogId: dhuhr.id,
        fardStatus: FardStatus.prayed,
        punctualityStatus: PunctualityStatus.lateWithinTime,
        jamaatStatus: JamaatStatus.alone,
      );

      final updated = (await repository.getPrayerLogsForDate(
        date,
      )).singleWhere((log) => log.id == dhuhr.id);

      expect(updated.fardStatus, FardStatus.prayed.value);
      expect(updated.punctualityStatus, PunctualityStatus.lateWithinTime.value);
      expect(updated.jamaatStatus, JamaatStatus.alone.value);
      expect(updated.syncStatus, SyncStatus.pendingUpdate.value);
    },
  );

  test('can unmark fard status after accidental selection', () async {
    final date = DateTime(2026, 5, 16);

    await repository.ensurePrayerLogsForDate(date);
    final fajr = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);

    await repository.updateFardStatus(
      prayerLogId: fajr.id,
      fardStatus: FardStatus.prayed,
      punctualityStatus: PunctualityStatus.onTime,
      jamaatStatus: JamaatStatus.congregation,
    );
    await repository.updateFardStatus(
      prayerLogId: fajr.id,
      fardStatus: FardStatus.notMarked,
    );

    final updated = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.id == fajr.id);

    expect(updated.fardStatus, FardStatus.notMarked.value);
    expect(updated.punctualityStatus, PunctualityStatus.notApplicable.value);
    expect(updated.jamaatStatus, JamaatStatus.notApplicable.value);
  });

  test('updates sunnah, witr, and note fields', () async {
    final date = DateTime(2026, 5, 16);

    await repository.ensurePrayerLogsForDate(date);
    final isha = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.isha.value);

    await repository.updateSunnahAfterStatus(
      prayerLogId: isha.id,
      status: SunnahStatus.prayed,
    );
    await repository.updateWitrStatus(
      prayerLogId: isha.id,
      status: WitrStatus.prayed,
    );
    await repository.updateNote(
      prayerLogId: isha.id,
      note: 'Prayed after returning home',
    );

    final updated = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.id == isha.id);

    expect(updated.sunnahAfterStatus, SunnahStatus.prayed.value);
    expect(updated.witrStatus, WitrStatus.prayed.value);
    expect(updated.note, 'Prayed after returning home');
    expect(updated.syncStatus, SyncStatus.pendingUpdate.value);
  });

  test('clears blank prayer notes', () async {
    final date = DateTime(2026, 5, 16);

    await repository.ensurePrayerLogsForDate(date);
    final fajr = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);

    await repository.updateNote(prayerLogId: fajr.id, note: '  ');

    final updated = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.id == fajr.id);

    expect(updated.note, isNull);
  });
}
