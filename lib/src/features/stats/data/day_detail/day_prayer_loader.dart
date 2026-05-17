part of 'day_detail_repository.dart';

Future<List<DayPrayerRecord>> _loadPrayerRecords(
  AppDatabase database,
  DateTime day,
) async {
  final definitions = await (database.select(
    database.prayerDefinitions,
  )..where((definition) => definition.isActive.equals(true))).get();
  final displayKeyByName = {
    for (final definition in definitions)
      definition.prayerName: definition.displayNameKey,
  };
  final logs =
      await (database.select(database.prayerLogs)
            ..where((log) => log.prayerDate.equals(day))
            ..orderBy([(log) => OrderingTerm.asc(log.prayerName)]))
          .get();

  return [
    for (final log in logs)
      DayPrayerRecord(
        prayerName: log.prayerName,
        displayNameKey: displayKeyByName[log.prayerName] ?? log.prayerName,
        fardStatus: log.fardStatus,
        punctualityStatus: log.punctualityStatus,
        jamaatStatus: log.jamaatStatus,
        sunnahBeforeStatus: log.sunnahBeforeStatus,
        sunnahAfterStatus: log.sunnahAfterStatus,
        witrStatus: log.witrStatus,
        isJumuah: log.isJumuah,
        jumuahStatus: log.jumuahStatus,
        note: log.note,
        loggedAt: log.loggedAt,
        completedAt: log.completedAt,
      ),
  ];
}
