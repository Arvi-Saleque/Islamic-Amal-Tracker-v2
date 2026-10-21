import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';

import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_date_utils.dart';

import '../../helpers/prayer_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late PrayerRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    repository = buildTestPrayerRepository(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
    );
    await database.seedInitialData();
  });

  Future<void> clearOutbox() => database.delete(database.syncOutbox).go();

  tearDown(() async {
    await database.close();
  });

  test('rejects future-date prayers', () async {
    final futureDate = DateTime.now().add(const Duration(days: 2));

    await expectLater(
      repository.ensurePrayerLogsForDate(futureDate),
      throwsStateError,
    );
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

  test('bootstraps prayer logs as local only without outbox upserts', () async {
    final date = DateTime(2026, 5, 16);

    await repository.ensurePrayerLogsForDate(date);

    final logs = await repository.getPrayerLogsForDate(date);
    final operations = await outboxDao.getPendingOperations();

    expect(operations, isEmpty);
    expect(
      logs.every((log) => log.syncStatus == SyncRecordStatuses.localOnly),
      isTrue,
    );
    expect(logs.every((log) => log.sourceDeviceId != null), isTrue);
  });

  test('marks fard done and enqueues complete mapped payload', () async {
    final date = DateTime(2026, 5, 16);
    await repository.ensurePrayerLogsForDate(date);
    await clearOutbox();
    final fajr = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);

    await repository.updateFardStatus(
      prayerLogId: fajr.id,
      fardStatus: FardStatus.prayed,
      punctualityStatus: PunctualityStatus.onTime,
      jamaatStatus: JamaatStatus.congregation,
    );

    final updated = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.id == fajr.id);
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(updated.fardStatus, FardStatus.prayed.value);
    expect(updated.version, 2);
    expect(updated.sourceDeviceId, isNotNull);
    expect(operation.recordTableName, SyncTableNames.prayerLogs);
    expect(operation.recordRemoteId, updated.remoteId);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.baseVersion, 0);
    expect(payload['local_date'], syncDateOnly(updated.prayerDate));
    expect(payload['prayer_key'], PrayerName.fajr.value);
    expect(payload['fard_status'], FardStatus.prayed.value);
    expect(payload['punctuality_status'], PunctualityStatus.onTime.value);
    expect(payload['jamaat_status'], JamaatStatus.congregation.value);
    expect(payload['sunnah_before_status'], updated.sunnahBeforeStatus);
    expect(payload['sunnah_after_status'], updated.sunnahAfterStatus);
    expect(payload['witr_status'], updated.witrStatus);
    expect(payload['jumuah_status'], updated.jumuahStatus);
    expect(payload['remote_id'], updated.remoteId);
    expect(payload['version'], 2);
    final payloadUpdatedAt = DateTime.parse(payload['updated_at'] as String);
    expect(
      payloadUpdatedAt.toUtc().difference(updated.updatedAt.toUtc()).abs(),
      lessThan(const Duration(seconds: 1)),
    );
  });

  test('marks missed and kaza with previous base versions', () async {
    final date = DateTime(2026, 5, 16);
    await repository.ensurePrayerLogsForDate(date);
    await clearOutbox();
    final dhuhr = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.dhuhr.value);

    await repository.updateFardStatus(
      prayerLogId: dhuhr.id,
      fardStatus: FardStatus.missed,
    );
    await repository.updateFardStatus(
      prayerLogId: dhuhr.id,
      fardStatus: FardStatus.kaza,
    );

    final updated = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.id == dhuhr.id);
    final operations = await outboxDao.getPendingOperations();

    expect(updated.fardStatus, FardStatus.kaza.value);
    expect(updated.version, 3);
    expect(operations.map((operation) => operation.baseVersion), [0, 2]);
  });

  test('updates sunnah before, sunnah after, and witr with upserts', () async {
    final date = DateTime(2026, 5, 16);
    await repository.ensurePrayerLogsForDate(date);
    await clearOutbox();
    final fajr = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);
    final isha = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.isha.value);

    await repository.updateSunnahBeforeStatus(
      prayerLogId: fajr.id,
      status: SunnahStatus.prayed,
    );
    await repository.updateSunnahAfterStatus(
      prayerLogId: isha.id,
      status: SunnahStatus.prayed,
    );
    await repository.updateWitrStatus(
      prayerLogId: isha.id,
      status: WitrStatus.prayed,
    );

    final operations = await outboxDao.getPendingOperations();
    final payloads = operations
        .map(
          (operation) =>
              jsonDecode(operation.payloadJson) as Map<String, dynamic>,
        )
        .toList();

    expect(operations, hasLength(3));
    expect(payloads[0]['sunnah_before_status'], SunnahStatus.prayed.value);
    expect(payloads[1]['sunnah_after_status'], SunnahStatus.prayed.value);
    expect(payloads[2]['witr_status'], WitrStatus.prayed.value);
    expect(payloads[2]['version'], 3);
  });

  test('rolls back fard status when outbox enqueue throws', () async {
    final date = DateTime(2026, 5, 16);
    await repository.ensurePrayerLogsForDate(date);
    await clearOutbox();
    final fajr = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);
    final failingRepository = buildTestPrayerRepository(
      database: database,
      outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
    );

    await expectLater(
      failingRepository.updateFardStatus(
        prayerLogId: fajr.id,
        fardStatus: FardStatus.prayed,
      ),
      throwsStateError,
    );

    final unchanged = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.id == fajr.id);
    expect(unchanged.fardStatus, FardStatus.notMarked.value);
    expect(unchanged.version, 1);
    expect(await outboxDao.getPendingOperations(), isEmpty);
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

  test(
    'switches existing Friday Dhuhr log into Jumuah mode if untouched',
    () async {
      final friday = DateTime(2026, 5, 15);

      await repository.ensurePrayerLogsForDate(friday);
      final original = (await repository.getPrayerLogsForDate(
        friday,
      )).singleWhere((log) => log.prayerName == PrayerName.dhuhr.value);

      // Leave untouched! Do not update FardStatus here.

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
    },
  );

  test(
    'converts touched Friday Dhuhr into Jumuah while preserving prayed state',
    () async {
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

      // Enabling Jumuah tracking converts the Friday Dhuhr row while
      // preserving the user's completed-prayer intent: it was a Dhuhr.
      expect(updated.isJumuah, isTrue);
      expect(updated.fardRakat, 2);
      expect(updated.fardStatus, FardStatus.notMarked.value);
      expect(updated.jumuahStatus, JumuahStatus.prayedDhuhrInstead.value);
    },
  );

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
    expect(updated.syncStatus, SyncStatus.pending.value);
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
      expect(updated.syncStatus, SyncStatus.pending.value);
    },
  );

  test('records late fard once when repeated value is unchanged', () async {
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
    await repository.updateFardStatus(
      prayerLogId: dhuhr.id,
      fardStatus: FardStatus.prayed,
      punctualityStatus: PunctualityStatus.lateWithinTime,
      jamaatStatus: JamaatStatus.alone,
    );

    final events = await database.select(database.trackerActionEvents).get();

    expect(events, hasLength(1));
    expect(events.single.itemType, SmartItemType.prayer.value);
    expect(events.single.itemId, dhuhr.id);
    expect(events.single.actionType, SmartActionType.markedLate.value);
    expect(events.single.relatedPrayer, PrayerName.dhuhr.value);
    expect(events.single.source, SmartEventSource.manual.value);
  });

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
    final dhuhrOriginal = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.dhuhr.value);
    await repository.updateSunnahBeforeStatus(
      prayerLogId: dhuhrOriginal.id,
      status: SunnahStatus.prayed,
    );
    await clearOutbox();

    await repository.markElapsedPendingPrayerPartsMissed(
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

    final dhuhr = logs.singleWhere(
      (log) => log.prayerName == PrayerName.dhuhr.value,
    );
    final asr = logs.singleWhere(
      (log) => log.prayerName == PrayerName.asr.value,
    );
    expect(dhuhr.sunnahBeforeStatus, SunnahStatus.prayed.value);
    expect(dhuhr.sunnahAfterStatus, SunnahStatus.missed.value);
    expect(asr.sunnahBeforeStatus, SunnahStatus.notApplicable.value);

    final operations = await outboxDao.getPendingOperations();
    final dhuhrOperation = operations.singleWhere((operation) {
      final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;
      return payload['prayer_key'] == PrayerName.dhuhr.value;
    });
    final payload =
        jsonDecode(dhuhrOperation.payloadJson) as Map<String, dynamic>;

    expect(dhuhr.version, 3);
    expect(dhuhr.sourceDeviceId, isNotNull);
    expect(dhuhrOperation.recordTableName, SyncTableNames.prayerLogs);
    expect(dhuhrOperation.operationType, SyncOperationTypes.upsert);
    expect(dhuhrOperation.baseVersion, 2);
    expect(payload['local_date'], syncDateOnly(dhuhr.prayerDate));
    expect(payload['prayer_key'], PrayerName.dhuhr.value);
    expect(payload['fard_status'], FardStatus.missed.value);
    expect(payload['sunnah_before_status'], SunnahStatus.prayed.value);
    expect(payload['sunnah_after_status'], SunnahStatus.missed.value);
    expect(payload['remote_id'], dhuhr.remoteId);
    expect(payload['version'], 3);
    expect(payload['updated_at'], isNotNull);
  });

  test(
    'rolls back elapsed missed updates when outbox enqueue throws',
    () async {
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
      await repository.updateSunnahBeforeStatus(
        prayerLogId: fajr.id,
        status: SunnahStatus.prayed,
      );
      await clearOutbox();
      final failingRepository = buildTestPrayerRepository(
        database: database,
        outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
      );

      await expectLater(
        failingRepository.markElapsedPendingPrayerPartsMissed(
          date: date,
          times: times,
          now: DateTime(2026, 5, 16, 7),
        ),
        throwsStateError,
      );

      final updatedFajr = (await repository.getPrayerLogsForDate(
        date,
      )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);
      expect(updatedFajr.fardStatus, FardStatus.notMarked.value);
      expect(updatedFajr.sunnahBeforeStatus, SunnahStatus.prayed.value);
      expect(updatedFajr.version, 2);
      expect(await outboxDao.getPendingOperations(), isEmpty);
    },
  );

  test('marks elapsed pending Jumuah as missed', () async {
    final friday = DateTime(2026, 5, 15);
    final times = DailyPrayerTimes(
      date: friday,
      fajr: const TimeOfDay(hour: 5, minute: 0),
      sunrise: const TimeOfDay(hour: 6, minute: 0),
      dhuhr: const TimeOfDay(hour: 12, minute: 0),
      asr: const TimeOfDay(hour: 15, minute: 0),
      maghrib: const TimeOfDay(hour: 18, minute: 0),
      isha: const TimeOfDay(hour: 20, minute: 0),
      timezone: 'Asia/Dhaka',
      methodName: 'Test',
    );

    await repository.ensurePrayerLogsForDate(
      friday,
      jumuahTrackingEnabled: true,
    );
    await repository.markElapsedPendingPrayerPartsMissed(
      date: friday,
      times: times,
      now: DateTime(2026, 5, 15, 16),
    );

    final jumuah = (await repository.getPrayerLogsForDate(
      friday,
    )).singleWhere((log) => log.isJumuah);

    expect(jumuah.jumuahStatus, JumuahStatus.missed.value);
    expect(jumuah.fardStatus, FardStatus.notMarked.value);
  });

  test(
    'elapsed pending sync is idempotent after statuses are updated',
    () async {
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
      await clearOutbox();
      await repository.markElapsedPendingPrayerPartsMissed(
        date: date,
        times: times,
        now: DateTime(2026, 5, 16, 7),
      );
      final firstFajr = (await repository.getPrayerLogsForDate(
        date,
      )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);
      final firstOperationCount = await outboxDao.countPendingOperations();

      await Future<void>.delayed(const Duration(milliseconds: 2));
      await repository.markElapsedPendingPrayerPartsMissed(
        date: date,
        times: times,
        now: DateTime(2026, 5, 16, 7),
      );
      final secondFajr = (await repository.getPrayerLogsForDate(
        date,
      )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);

      expect(secondFajr.fardStatus, FardStatus.missed.value);
      expect(secondFajr.updatedAt, firstFajr.updatedAt);
      expect(await outboxDao.countPendingOperations(), firstOperationCount);

      final events = await database.select(database.trackerActionEvents).get();
      expect(events, hasLength(1));
      expect(events.single.actionType, SmartActionType.markedMissed.value);
      expect(events.single.source, SmartEventSource.autoSync.value);
    },
  );

  test('marks each fard missed only after its prayer window ends', () async {
    final date = DateTime(2026, 5, 16);
    final tomorrow = DateTime(2026, 5, 17);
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
    final tomorrowTimes = DailyPrayerTimes(
      date: tomorrow,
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

    Future<String> statusOf(PrayerName prayer) async {
      final logs = await repository.getPrayerLogsForDate(date);
      return logs
          .singleWhere((log) => log.prayerName == prayer.value)
          .fardStatus;
    }

    await repository.markElapsedPendingPrayerPartsMissed(
      date: date,
      times: times,
      tomorrowTimes: tomorrowTimes,
      now: DateTime(2026, 5, 16, 6, 30),
    );
    expect(await statusOf(PrayerName.fajr), FardStatus.missed.value);
    expect(await statusOf(PrayerName.dhuhr), FardStatus.notMarked.value);

    await repository.markElapsedPendingPrayerPartsMissed(
      date: date,
      times: times,
      tomorrowTimes: tomorrowTimes,
      now: DateTime(2026, 5, 16, 18, 30),
    );
    expect(await statusOf(PrayerName.dhuhr), FardStatus.missed.value);
    expect(await statusOf(PrayerName.asr), FardStatus.missed.value);
    expect(await statusOf(PrayerName.maghrib), FardStatus.notMarked.value);

    await repository.markElapsedPendingPrayerPartsMissed(
      date: date,
      times: times,
      tomorrowTimes: tomorrowTimes,
      now: DateTime(2026, 5, 16, 20, 30),
    );
    expect(await statusOf(PrayerName.maghrib), FardStatus.missed.value);

    await repository.markElapsedPendingPrayerPartsMissed(
      date: date,
      times: times,
      tomorrowTimes: tomorrowTimes,
      now: DateTime(2026, 5, 17, 5, 30),
    );
    expect(await statusOf(PrayerName.isha), FardStatus.missed.value);
  });

  test('does not mark Isha missed without tomorrow Fajr time', () async {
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
    await repository.markElapsedPendingPrayerPartsMissed(
      date: date,
      times: times,
      now: DateTime(2026, 5, 17, 4),
    );

    final isha = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.isha.value);

    expect(isha.fardStatus, FardStatus.notMarked.value);
  });

  test('marks elapsed pending witr as missed after Isha window', () async {
    final date = DateTime(2026, 5, 16);
    final tomorrow = DateTime(2026, 5, 17);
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
    final tomorrowTimes = DailyPrayerTimes(
      date: tomorrow,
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

    await repository.markElapsedPendingPrayerPartsMissed(
      date: date,
      times: times,
      tomorrowTimes: tomorrowTimes,
      now: DateTime(2026, 5, 17, 5, 30),
    );

    final isha = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.isha.value);

    expect(isha.fardStatus, FardStatus.missed.value);
    expect(isha.witrStatus, WitrStatus.missed.value);
  });

  test(
    'Asr stays valid until sunset and Isha/Witr until the next Fajr',
    () async {
      final date = DateTime(2026, 5, 16);
      final tomorrow = DateTime(2026, 5, 17);
      DailyPrayerTimes timesFor(DateTime d) => DailyPrayerTimes(
        date: d,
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

      Future<PrayerLog> logOf(PrayerName prayer) async {
        final logs = await repository.getPrayerLogsForDate(date);
        return logs.singleWhere((log) => log.prayerName == prayer.value);
      }

      Future<void> syncAt(DateTime now) {
        return repository.markElapsedPendingPrayerPartsMissed(
          date: date,
          times: timesFor(date),
          tomorrowTimes: timesFor(tomorrow),
          now: now,
        );
      }

      // 17:50 is inside the makruh sunset window, but Asr is still valid.
      await syncAt(DateTime(2026, 5, 16, 17, 50));
      expect(
        (await logOf(PrayerName.asr)).fardStatus,
        FardStatus.notMarked.value,
      );

      await syncAt(DateTime(2026, 5, 16, 18, 0));
      expect((await logOf(PrayerName.asr)).fardStatus, FardStatus.missed.value);

      // Clock midnight and after: Isha and Witr are still valid.
      await syncAt(DateTime(2026, 5, 16, 23, 59));
      await syncAt(DateTime(2026, 5, 17, 0, 30));
      final ishaAtNight = await logOf(PrayerName.isha);
      expect(ishaAtNight.fardStatus, FardStatus.notMarked.value);
      expect(ishaAtNight.witrStatus, WitrStatus.notMarked.value);

      // Next Fajr: now they are qaza.
      await syncAt(DateTime(2026, 5, 17, 5, 0));
      final ishaAtFajr = await logOf(PrayerName.isha);
      expect(ishaAtFajr.fardStatus, FardStatus.missed.value);
      expect(ishaAtFajr.witrStatus, WitrStatus.missed.value);
    },
  );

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
    expect(updated.syncStatus, SyncStatus.pending.value);
  });

  test('records sunnah completion and undo without duplicate writes', () async {
    final date = DateTime(2026, 5, 16);

    await repository.ensurePrayerLogsForDate(date);
    final fajr = (await repository.getPrayerLogsForDate(
      date,
    )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);

    await repository.updateSunnahBeforeStatus(
      prayerLogId: fajr.id,
      status: SunnahStatus.prayed,
    );
    await repository.updateSunnahBeforeStatus(
      prayerLogId: fajr.id,
      status: SunnahStatus.prayed,
    );
    await repository.updateSunnahBeforeStatus(
      prayerLogId: fajr.id,
      status: SunnahStatus.notMarked,
    );

    final events = await database.select(database.trackerActionEvents).get();

    expect(events.map((event) => event.actionType), [
      SmartActionType.completed.value,
      SmartActionType.uncompleted.value,
    ]);
    expect(
      events.every((event) => event.metadataJson == '{"part":"sunnah_before"}'),
      isTrue,
    );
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

  test('Prayer page allows editing the earliest valid boundary date', () async {
    final fixedRepository = buildTestPrayerRepository(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
      nowProvider: () => DateTime(2026, 6, 27, 18),
    );
    final boundaryDate = DateTime(2026, 6, 21);

    await fixedRepository.ensurePrayerLogsForDate(boundaryDate);
    await clearOutbox();

    final fajr = (await fixedRepository.getPrayerLogsForDate(
      boundaryDate,
    )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);

    await fixedRepository.updateFardStatus(
      prayerLogId: fajr.id,
      fardStatus: FardStatus.prayed,
      enforcePrayerPageEditWindow: true,
    );

    final updated = (await fixedRepository.getPrayerLogsForDate(
      boundaryDate,
    )).singleWhere((log) => log.id == fajr.id);

    expect(updated.fardStatus, FardStatus.prayed.value);
    expect(updated.version, fajr.version + 1);
    expect(await outboxDao.getPendingOperations(), hasLength(1));
  });

  test(
    'Prayer page rejects dates older than the 7-day window without writes',
    () async {
      final fixedRepository = buildTestPrayerRepository(
        database: database,
        outboxWriter: SyncOutboxWriter(outboxDao),
        nowProvider: () => DateTime(2026, 6, 27, 18),
      );
      final tooOldDate = DateTime(2026, 6, 20);

      await fixedRepository.ensurePrayerLogsForDate(tooOldDate);
      await clearOutbox();

      final fajr = (await fixedRepository.getPrayerLogsForDate(
        tooOldDate,
      )).singleWhere((log) => log.prayerName == PrayerName.fajr.value);

      await expectLater(
        fixedRepository.updateFardStatus(
          prayerLogId: fajr.id,
          fardStatus: FardStatus.prayed,
          enforcePrayerPageEditWindow: true,
        ),
        throwsArgumentError,
      );

      final afterRejection = (await fixedRepository.getPrayerLogsForDate(
        tooOldDate,
      )).singleWhere((log) => log.id == fajr.id);

      expect(afterRejection.fardStatus, fajr.fardStatus);
      expect(afterRejection.version, fajr.version);
      expect(afterRejection.updatedAt, fajr.updatedAt);
      expect(await outboxDao.getPendingOperations(), isEmpty);
    },
  );

  test('default old Prayer mutation remains available for Kaza flow', () async {
    final fixedRepository = buildTestPrayerRepository(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
      nowProvider: () => DateTime(2026, 6, 27, 18),
    );
    final oldDate = DateTime(2026, 5, 16);

    await fixedRepository.ensurePrayerLogsForDate(oldDate);
    await clearOutbox();

    final dhuhr = (await fixedRepository.getPrayerLogsForDate(
      oldDate,
    )).singleWhere((log) => log.prayerName == PrayerName.dhuhr.value);

    await fixedRepository.updateFardStatus(
      prayerLogId: dhuhr.id,
      fardStatus: FardStatus.kaza,
    );

    final updated = (await fixedRepository.getPrayerLogsForDate(
      oldDate,
    )).singleWhere((log) => log.id == dhuhr.id);

    expect(updated.fardStatus, FardStatus.kaza.value);
    expect(updated.version, dhuhr.version + 1);
    expect(await outboxDao.getPendingOperations(), hasLength(1));
  });
}

class _ThrowingSyncOutboxWriter extends SyncOutboxWriter {
  const _ThrowingSyncOutboxWriter(super.outboxDao);

  @override
  Future<void> enqueueUpsert({
    required String tableName,
    required String recordRemoteId,
    required Map<String, dynamic> payloadJson,
    required int baseVersion,
  }) async {
    throw StateError('forced outbox failure');
  }
}
