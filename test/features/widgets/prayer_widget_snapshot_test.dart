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

  test('PrayerWidgetSnapshot Theme fields JSON round-trip and defaults', () {
    const snapshot = PrayerWidgetSnapshot(
      localeCode: 'en',
      themeMode: 'blackGold',
      backgroundColor: '#000000',
      primaryTextColor: '#E5E7EB',
      secondaryTextColor: '#9CA3AF',
      accentColor: '#F59E0B',
      borderColor: '#374151',
      secondarySurfaceColor: '#1F2937',
      inverseTextColor: '#111827',
      disabledColor: '#4B5563',
      progressTrackColor: '#1F2937',
      dangerColor: '#DC2626',
      isDark: true,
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
      currentParts: [],
      prayers: [],
      todayFardStatuses: [],
      missedPrayersText: 'None',
      snapshotDateIso: '2026-05-30',
      lastUpdatedIso: '2026-05-30T12:10:00.000',
    );

    final json = snapshot.toJson();
    final decoded = PrayerWidgetSnapshot.fromJson(json);

    expect(decoded.backgroundColor, '#000000');
    expect(decoded.primaryTextColor, '#E5E7EB');
    expect(decoded.secondaryTextColor, '#9CA3AF');
    expect(decoded.accentColor, '#F59E0B');
    expect(decoded.borderColor, '#374151');
    expect(decoded.secondarySurfaceColor, '#1F2937');
    expect(decoded.inverseTextColor, '#111827');
    expect(decoded.disabledColor, '#4B5563');
    expect(decoded.progressTrackColor, '#1F2937');
    expect(decoded.dangerColor, '#DC2626');
    expect(decoded.isDark, isTrue);
  });

  test(
    'Legacy JSON parses with correct fallback chains and luminance derivation',
    () {
      final legacyJson = {
        'localeCode': 'en',
        'themeMode': 'iamLight',
        'isCurrentFardActive': false,
        'currentPrayerKey': '',
        'currentPrayerLabel': 'Prayer',
        'currentPrayerStartText': '--',
        'currentPrayerEndText': '--',
        'nextPrayerKey': '',
        'nextPrayerLabel': '',
        'nextPrayerTimeText': '',
        'nextPrayerPrefix': 'Next',
        'nextPrayerText': '',
        'fardCompactActionLabel': 'Mark Fard',
        'fardCompactCompletedLabel': 'Fard Done ✓',
        'openPrayerCompactLabel': 'Open Prayer',
        'nextPrayerCompactPrefix': 'Next',
        'timeRemainingPrefix': 'Remaining',
        'fardActionLabel': 'Open app',
        'undoLabel': 'Undo',
        'openAppLabel': 'Open app',
        'currentParts': [],
        'prayers': [],
        'todayFardStatuses': [],
        'missedPrayersText': '',
        'snapshotDateIso': '',
        'lastUpdatedIso': '2026-05-30T12:10:00.000',
      };

      final decoded = PrayerWidgetSnapshot.fromJson(legacyJson);

      // Checks legacy non-theme defaults are preserved
      expect(legacyJson['lastUpdatedIso'], '2026-05-30T12:10:00.000');
      expect(decoded.lastUpdatedIso, '2026-05-30T12:10:00.000');

      // Checks theme color default hexes are populated
      expect(decoded.backgroundColor, '#161410');
      expect(decoded.primaryTextColor, '#F8F4E8');
      expect(decoded.accentColor, '#D4AF37');

      // Checks luminance derivation of isDark
      // #161410 is very dark, so isDark should be true
      expect(decoded.isDark, isTrue);
    },
  );

  test('Luminance derivation works for light background legacy snapshots', () {
    final lightBgJson = {
      'localeCode': 'en',
      'themeMode': 'iamLight',
      'backgroundColor': '#FFFFFF', // pure white
      'isCurrentFardActive': false,
      'currentPrayerKey': '',
      'currentPrayerLabel': 'Prayer',
      'currentParts': [],
      'prayers': [],
      'todayFardStatuses': [],
      'missedPrayersText': '',
      'snapshotDateIso': '',
    };

    final decoded = PrayerWidgetSnapshot.fromJson(lightBgJson);
    expect(decoded.isDark, isFalse);
  });

  test('Luminance derivation works for dark background legacy snapshots', () {
    final darkBgJson = {
      'localeCode': 'en',
      'themeMode': 'iamDark',
      'backgroundColor': '#1E1E1E', // very dark grey
      'isCurrentFardActive': false,
      'currentPrayerKey': '',
      'currentPrayerLabel': 'Prayer',
      'currentParts': [],
      'prayers': [],
      'todayFardStatuses': [],
      'missedPrayersText': '',
      'snapshotDateIso': '',
    };

    final decoded = PrayerWidgetSnapshot.fromJson(darkBgJson);
    expect(decoded.isDark, isTrue);
  });
}
