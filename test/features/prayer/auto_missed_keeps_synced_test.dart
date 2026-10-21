import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';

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

  tearDown(() async {
    await database.close();
  });

  test(
    'auto-missed on a synced row keeps it synced, so the next edit is accepted',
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
      // As after a push or pull: synced with the server's version.
      await database
          .update(database.prayerLogs)
          .write(
            const PrayerLogsCompanion(
              syncStatus: Value(SyncRecordStatuses.synced),
              version: Value(4),
            ),
          );
      await database.delete(database.syncOutbox).go();

      await repository.markElapsedPendingPrayerPartsMissed(
        date: date,
        times: times,
        now: DateTime(2026, 5, 16, 16),
      );

      final dhuhr = (await repository.getPrayerLogsForDate(
        date,
      )).singleWhere((log) => log.prayerName == PrayerName.dhuhr.value);
      expect(dhuhr.fardStatus, FardStatus.missed.value);
      expect(dhuhr.syncStatus, SyncRecordStatuses.synced);
      expect(dhuhr.version, 4);
      expect(await outboxDao.getPendingOperations(), isEmpty);

      // The user then marks the sunnah after Dhuhr as prayed.
      await repository.updateSunnahAfterStatus(
        prayerLogId: dhuhr.id,
        status: SunnahStatus.prayed,
      );

      final operation = (await outboxDao.getPendingOperations()).single;
      expect(operation.baseVersion, 4);
    },
  );
}
