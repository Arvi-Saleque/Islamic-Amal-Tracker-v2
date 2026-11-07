import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/presentation/widgets/prayer_day_excused.dart';

void main() {
  group('whole-day excused switch', () {
    test('the day flag is one synced setting per calendar day', () {
      expect(
        prayerDayExcusedSettingKey(DateTime(2026, 11, 7)),
        'prayer.day_excused.2026-11-07',
      );
      expect(
        prayerDayExcusedSettingKey(DateTime(2026, 1, 5, 23, 59)),
        'prayer.day_excused.2026-01-05',
      );
    });

    test('turning on with every prayer already done changes nothing', () {
      final logs = [
        _log(PrayerName.fajr, FardStatus.kaza),
        _log(PrayerName.dhuhr, FardStatus.prayed),
        _log(PrayerName.asr, FardStatus.excused),
      ];
      expect(dayExcusedTargets(logs, on: true), isEmpty);
    });

    test('turning on excuses open and missed prayers, never done ones', () {
      final fajr = _log(PrayerName.fajr, FardStatus.prayed);
      final dhuhr = _log(PrayerName.dhuhr, FardStatus.kaza);
      final asr = _log(PrayerName.asr, FardStatus.notMarked);
      final maghrib = _log(PrayerName.maghrib, FardStatus.missed);
      final jumuah = _jumuah(JumuahStatus.notMarked);
      final prayedJumuah = _jumuah(JumuahStatus.prayedJumuah);
      final targets = dayExcusedTargets([
        fajr,
        dhuhr,
        asr,
        maghrib,
        jumuah,
        prayedJumuah,
      ], on: true);
      expect(targets, [asr, maghrib, jumuah]);
    });

    test('turning off resets only the excused ones', () {
      final fajr = _log(PrayerName.fajr, FardStatus.prayed);
      final asr = _log(PrayerName.asr, FardStatus.excused);
      final jumuah = _jumuah(JumuahStatus.excused);
      expect(dayExcusedTargets([fajr, asr, jumuah], on: false), [asr, jumuah]);
    });
  });
}

PrayerLog _log(PrayerName name, FardStatus status) => PrayerLog(
  id: 'log-${name.value}',
  remoteId: 'remote-${name.value}',
  prayerDate: DateTime(2026, 11, 6),
  prayerName: name.value,
  fardRakat: 4,
  fardStatus: status.value,
  punctualityStatus: PunctualityStatus.notApplicable.value,
  jamaatStatus: JamaatStatus.notApplicable.value,
  sunnahBeforeRakat: 0,
  sunnahBeforeStatus: SunnahStatus.notMarked.value,
  sunnahAfterRakat: 0,
  sunnahAfterStatus: SunnahStatus.notMarked.value,
  witrRakat: 0,
  witrStatus: WitrStatus.notApplicable.value,
  isJumuah: false,
  jumuahStatus: JumuahStatus.notMarked.value,
  isArchived: false,
  syncStatus: SyncRecordStatuses.synced,
  createdAt: DateTime.utc(2026, 11, 6),
  updatedAt: DateTime.utc(2026, 11, 6),
  version: 1,
);

PrayerLog _jumuah(JumuahStatus status) =>
    _log(PrayerName.dhuhr, FardStatus.notMarked).copyWith(
      id: 'jumuah-${status.value}',
      isJumuah: true,
      jumuahStatus: status.value,
    );
