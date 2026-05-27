import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';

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

  test('uses Jumuah in place of Friday Dhuhr when enabled', () async {
    final friday = DateTime(2026, 5, 15);

    await repository.ensurePrayerLogsForDate(
      friday,
      jumuahTrackingEnabled: true,
    );

    final logs = await repository.getPrayerLogsForDate(friday);
    final dhuhr = logs.singleWhere(
      (log) => log.prayerName == PrayerName.dhuhr.value,
    );

    expect(logs, hasLength(5));
    expect(dhuhr.isJumuah, isTrue);
    expect(dhuhr.fardRakat, 2);
    expect(dhuhr.sunnahBeforeRakat, 4);
    expect(dhuhr.sunnahAfterRakat, 4);
    expect(dhuhr.jumuahStatus, JumuahStatus.notMarked.value);
  });

  test('keeps normal Dhuhr when Jumuah tracking is disabled', () async {
    final friday = DateTime(2026, 5, 15);

    await repository.ensurePrayerLogsForDate(friday);

    final dhuhr = (await repository.getPrayerLogsForDate(
      friday,
    )).singleWhere((log) => log.prayerName == PrayerName.dhuhr.value);

    expect(dhuhr.isJumuah, isFalse);
    expect(dhuhr.fardRakat, 4);
    expect(dhuhr.sunnahBeforeRakat, 4);
    expect(dhuhr.sunnahAfterRakat, 2);
  });

  test('switches existing Friday Dhuhr log into Jumuah mode', () async {
    final friday = DateTime(2026, 5, 15);

    await repository.ensurePrayerLogsForDate(friday);
    final original = (await repository.getPrayerLogsForDate(
      friday,
    )).singleWhere((log) => log.prayerName == PrayerName.dhuhr.value);
    await repository.updateFardStatus(
      prayerLogId: original.id,
      fardStatus: FardStatus.prayed,
      punctualityStatus: PunctualityStatus.onTime,
      jamaatStatus: JamaatStatus.congregation,
    );

    await repository.ensurePrayerLogsForDate(
      friday,
      jumuahTrackingEnabled: true,
    );

    final updated = (await repository.getPrayerLogsForDate(
      friday,
    )).singleWhere((log) => log.id == original.id);

    expect(updated.isJumuah, isTrue);
    expect(updated.fardRakat, 2);
    expect(updated.fardStatus, FardStatus.notMarked.value);
    expect(updated.jumuahStatus, JumuahStatus.notMarked.value);
    expect(updated.syncStatus, SyncStatus.pendingUpdate.value);
  });

  test('updates Jumuah status', () async {
    final friday = DateTime(2026, 5, 15);

    await repository.ensurePrayerLogsForDate(
      friday,
      jumuahTrackingEnabled: true,
    );
    final jumuah = (await repository.getPrayerLogsForDate(
      friday,
    )).singleWhere((log) => log.isJumuah);

    await repository.updateJumuahStatus(
      prayerLogId: jumuah.id,
      status: JumuahStatus.prayedJumuah,
    );

    final updated = (await repository.getPrayerLogsForDate(
      friday,
    )).singleWhere((log) => log.id == jumuah.id);

    expect(updated.jumuahStatus, JumuahStatus.prayedJumuah.value);
    expect(updated.fardStatus, FardStatus.notMarked.value);
    expect(updated.syncStatus, SyncStatus.pendingUpdate.value);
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

  test('marks elapsed pending fard prayers as missed', () async {
    final date = DateTime(2026, 5, 16);
    final times = DailyPrayerTimes(
      date: date,
      fajr: const TimeOfDay(hour: 5, minute: 0),
      sunrise: const TimeOfDay(hour: 6, minute: 0),
      dhuhr: const TimeOfDay(hour: 12, minute: 0),
      asr: const TimeOfDay(hour: 15, minute: 0),
      maghrib: const TimeOfDay(hour: 18, minute: 0),
      isha: const TimeOfDay(hour: 20, minute: 0),
      timezone: 'Asia/Dhaka',
      methodName: 'Test',
    );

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

    await repository.markElapsedPendingFardPrayersMissed(
      date: date,
      times: times,
      now: DateTime(2026, 5, 16, 16),
    );

    final logs = await repository.getPrayerLogsForDate(date);
    String statusOf(PrayerName prayer) =>
        logs.singleWhere((log) => log.prayerName == prayer.value).fardStatus;

    expect(statusOf(PrayerName.fajr), FardStatus.prayed.value);
    expect(statusOf(PrayerName.dhuhr), FardStatus.missed.value);
    expect(statusOf(PrayerName.asr), FardStatus.notMarked.value);
    expect(statusOf(PrayerName.maghrib), FardStatus.notMarked.value);
    expect(statusOf(PrayerName.isha), FardStatus.notMarked.value);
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
