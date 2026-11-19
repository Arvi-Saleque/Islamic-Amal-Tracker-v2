import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/prayer_widget_snapshot.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/prayer_widget_snapshot_service.dart';

/// The two night windows of a day offer different Isha prayers: the
/// early-morning one (12:00 AM until Fajr) yesterday's, the evening one
/// (after the Islamic midnight) today's. The app's snapshot must match what
/// the widget engine builds natively, or a widget mark after midnight lands
/// on the wrong day.
void main() {
  setUpAll(() => initializeDateFormatting('en'));

  final today = DateTime(2026, 10, 14);
  final yesterday = DateTime(2026, 10, 13);

  DailyPrayerTimes timesFor(DateTime date, String timezone) => DailyPrayerTimes(
    date: date,
    fajr: const TimeOfDay(hour: 4, minute: 40),
    sunrise: const TimeOfDay(hour: 5, minute: 55),
    dhuhr: const TimeOfDay(hour: 11, minute: 50),
    asr: const TimeOfDay(hour: 15, minute: 50),
    maghrib: const TimeOfDay(hour: 17, minute: 37),
    isha: const TimeOfDay(hour: 18, minute: 52),
    timezone: timezone,
    methodName: 'Karachi',
  );

  PrayerLog ishaLog(DateTime date, {required String witrStatus}) => PrayerLog(
    id: 'isha-${date.day}',
    remoteId: '123e4567-e89b-42d3-a456-4266141740${date.day}',
    prayerDate: date,
    prayerName: 'isha',
    fardRakat: 4,
    fardStatus: FardStatus.notMarked.value,
    punctualityStatus: PunctualityStatus.notApplicable.value,
    jamaatStatus: JamaatStatus.notApplicable.value,
    sunnahBeforeRakat: 0,
    sunnahBeforeStatus: SunnahStatus.notApplicable.value,
    sunnahAfterRakat: 2,
    sunnahAfterStatus: SunnahStatus.notMarked.value,
    witrRakat: 3,
    witrStatus: witrStatus,
    isJumuah: false,
    jumuahStatus: JumuahStatus.notMarked.value,
    syncStatus: SyncStatus.localOnly.value,
    createdAt: date,
    updatedAt: date,
    version: 1,
    isArchived: false,
  );

  List<PrayerWidgetPrayerSnapshot> nightWindows(String timezone) {
    final prayers = buildPrayerDaySnapshots(
      l10n: AppLocalizationsEn(),
      localeCode: 'en',
      times: timesFor(today, timezone),
      tomorrowTimes: timesFor(DateTime(2026, 10, 15), timezone),
      logs: [ishaLog(today, witrStatus: WitrStatus.notMarked.value)],
      previousDayLogs: [
        ishaLog(yesterday, witrStatus: WitrStatus.prayed.value),
      ],
      previousDateIso: '2026-10-13',
    );
    return prayers.where((p) => p.prayerKey == 'tahajjudNight').toList();
  }

  // Empty: times on the device clock. Asia/Dhaka: a saved location zone,
  // which makes the window starts TZDateTimes in that zone.
  for (final timezone in ['', 'Asia/Dhaka']) {
    test('night windows offer the right day\'s Isha (zone "$timezone")', () {
      final windows = nightWindows(timezone);
      expect(windows, hasLength(2));

      final earlyMorning = windows.first;
      expect(earlyMorning.parts, isNotEmpty);
      for (final part in earlyMorning.parts) {
        expect(part.id, startsWith(prayerWidgetPreviousDayPartPrefix));
        expect(part.dateIso, '2026-10-13');
      }
      final earlyWitr = earlyMorning.parts.singleWhere((p) => p.type == 'witr');
      expect(earlyWitr.status, WitrStatus.prayed.value);

      final evening = windows.last;
      expect(evening.parts, isNotEmpty);
      for (final part in evening.parts) {
        expect(part.id, isNot(startsWith(prayerWidgetPreviousDayPartPrefix)));
        expect(part.dateIso, isNull);
      }
      final eveningWitr = evening.parts.singleWhere((p) => p.type == 'witr');
      expect(eveningWitr.status, WitrStatus.notMarked.value);
    });
  }
}
