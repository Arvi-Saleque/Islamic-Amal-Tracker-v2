part of 'day_detail_repository.dart';

Future<List<DayKazaRecord>> _loadKazaRecords(
  AppDatabase database,
  DateTime day,
) async {
  final trackers = await database.select(database.kazaTrackers).get();
  final targetByPrayer = {
    for (final tracker in trackers) tracker.prayerName: tracker.dailyTarget,
  };
  final logs =
      await (database.select(database.kazaLogs)..where(
            (log) => log.logDate.equalsValue(day) & log.deletedAt.isNull(),
          ))
          .get();

  return [
    for (final log in logs)
      DayKazaRecord(
        prayerName: log.prayerName,
        completedCount: log.count,
        targetCount: targetByPrayer[log.prayerName],
        note: log.note,
        loggedAt: log.loggedAt,
      ),
  ];
}
