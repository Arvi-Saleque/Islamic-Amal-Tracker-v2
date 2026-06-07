import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/prayer_widget_snapshot.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/prayer_widget_snapshot_service.dart';

void main() {
  test('PrayerWidgetSnapshot round-trips through JSON', () {
    const snapshot = PrayerWidgetSnapshot(
      localeCode: 'en',
      themeMode: 'iamLight',
      bgColor: '#F7F6F1',
      primaryTextColor: '#1F2937',
      secondaryTextColor: '#4B5563',
      accentColor: '#E4B007',
      borderColor: '#E6E3DA',
      isCurrentFardActive: true,
      currentPrayerKey: 'dhuhr',
      currentPrayerLabel: 'Dhuhr',
      currentPrayerStartText: '12:05 PM',
      currentPrayerEndText: '4:32 PM',
      nextPrayerKey: 'asr',
      nextPrayerLabel: 'Asr',
      nextPrayerTimeText: '4:33 PM',
      nextPrayerPrefix: 'Next prayer',
      nextPrayerText: 'Next prayer: Asr 4:33 PM',
      fardCompactActionLabel: 'I prayed',
      fardCompactCompletedLabel: 'Fard ✓',
      openPrayerCompactLabel: 'Open Prayer',
      nextPrayerCompactPrefix: 'Next',
      timeRemainingPrefix: 'Remaining',
      fardActionLabel: 'Prayed Dhuhr',
      undoLabel: 'Undo',
      openAppLabel: 'Open prayer tracker',
      fardLabel: 'Fard',
      extraLabel: 'EXTRA',
      missedLabel: 'Missed',
      noneLabel: 'None',
      jamaahShortLabel: 'J',
      awalShortLabel: 'A',
      lateShortLabel: 'L',
      currentParts: [
        PrayerWidgetPartSnapshot(
          id: 'dhuhr_fard',
          prayerKey: 'dhuhr',
          type: 'fard',
          label: 'Fard',
          rakat: 4,
          status: 'not_marked',
          compactActionLabel: 'D ○',
          compactCompletedLabel: 'D ✓',
          actionLabel: 'Prayed Dhuhr',
          completedActionLabel: 'Dhuhr ✓',
          isPrimary: true,
          isActionEnabled: true,
        ),
      ],
      prayers: [],
      todayFardStatuses: [
        PrayerFardStatusSnapshot(
          prayerKey: 'dhuhr',
          shortLabel: 'Dhuhr',
          status: 'not_marked',
          isCurrent: true,
        ),
      ],
      missedPrayersText: 'None',
      snapshotDateIso: '2026-05-30',
      lastUpdatedIso: '2026-05-30T12:10:00.000',
    );

    final decoded = PrayerWidgetSnapshot.fromJson(snapshot.toJson());

    expect(decoded.currentPrayerKey, 'dhuhr');
    expect(decoded.snapshotDateIso, '2026-05-30');
    expect(decoded.currentParts.single.id, 'dhuhr_fard');
    expect(decoded.todayFardStatuses.single.isCurrent, isTrue);
  });

  test(
    'buildCurrentPrayerParts creates fard and current Sunnah/Witr actions',
    () {
      final now = DateTime(2026, 5, 30, 12);
      final log = PrayerLog(
        id: 'log-1',
        remoteId: '123e4567-e89b-42d3-a456-426614174000',
        prayerDate: DateTime(2026, 5, 30),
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
        witrStatus: WitrStatus.notMarked.value,
        isJumuah: false,
        jumuahStatus: JumuahStatus.notMarked.value,
        syncStatus: SyncStatus.localOnly.value,
        createdAt: now,
        updatedAt: now,
        version: 1,
        isArchived: false,
      );

      final parts = buildCurrentPrayerParts(
        l10n: AppLocalizationsEn(),
        prayerLabel: 'Isha',
        log: log,
        isCurrentFardActive: true,
      );

      expect(parts.map((part) => part.type), ['fard', 'sunnah_after', 'witr']);
      expect(parts.first.isPrimary, isTrue);
      expect(parts.every((part) => part.isActionEnabled), isTrue);
    },
  );
}
