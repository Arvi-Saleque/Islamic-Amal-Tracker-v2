part of 'day_detail_repository.dart';

Future<List<DayPrayerRecord>> _loadPrayerRecords(
  AppDatabase database,
  DateTime day,
) async {
  final definitions =
      await (database.select(database.prayerDefinitions)
            ..where((definition) => definition.isActive.equals(true))
            ..orderBy([
              (definition) => OrderingTerm.asc(definition.displayOrder),
            ]))
          .get();

  final settingRows =
      await (database.select(database.appSettings)..where(
            (setting) =>
                (setting.key.equals('prayer.jumuah_tracking_enabled') |
                    setting.key.equals(prayerGenderSettingKey)) &
                setting.deletedAt.isNull(),
          ))
          .get();
  String? settingValue(String key) =>
      settingRows.where((row) => row.key == key).firstOrNull?.value;
  // A brother's Friday Dhuhr is always Jumu'ah ([jumuahActiveFor]).
  final jumuahTrackingEnabled = jumuahActiveFor(
    prayerGenderFromValue(settingValue(prayerGenderSettingKey)),
    trackingSetting: settingValue('prayer.jumuah_tracking_enabled') == 'true',
  );

  final logs =
      await (database.select(database.prayerLogs)..where(
            (log) => log.prayerDate.equalsValue(day) & log.deletedAt.isNull(),
          ))
          .get();
  final logByName = {for (final log in logs) log.prayerName: log};

  final records = <DayPrayerRecord>[];
  for (final definition in definitions) {
    final name = definition.prayerName;
    final log = logByName[name];
    final shouldUseJumuah =
        jumuahTrackingEnabled &&
        day.weekday == DateTime.friday &&
        name == 'dhuhr';

    if (log != null) {
      records.add(
        DayPrayerRecord(
          prayerName: log.prayerName,
          displayNameKey: definition.displayNameKey,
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
      );
    } else {
      final sunnahBefore =
          (!shouldUseJumuah && definition.sunnahBeforeRakat == 0)
          ? SunnahStatus.notApplicable.value
          : SunnahStatus.notMarked.value;
      final sunnahAfter = (!shouldUseJumuah && definition.sunnahAfterRakat == 0)
          ? SunnahStatus.notApplicable.value
          : SunnahStatus.notMarked.value;
      final witr = (!shouldUseJumuah && definition.hasWitr)
          ? WitrStatus.notMarked.value
          : WitrStatus.notApplicable.value;

      records.add(
        DayPrayerRecord(
          prayerName: name,
          displayNameKey: definition.displayNameKey,
          fardStatus: FardStatus.notMarked.value,
          punctualityStatus: PunctualityStatus.notApplicable.value,
          jamaatStatus: JamaatStatus.notApplicable.value,
          sunnahBeforeStatus: sunnahBefore,
          sunnahAfterStatus: sunnahAfter,
          witrStatus: witr,
          isJumuah: shouldUseJumuah,
          jumuahStatus: JumuahStatus.notMarked.value,
          note: null,
          loggedAt: null,
          completedAt: null,
        ),
      );
    }
  }

  return records;
}
