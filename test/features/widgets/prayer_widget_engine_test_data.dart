import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/prayer_widget_snapshot.dart';

/// Shared inputs for the native prayer widget engine tests.

final _createdAt = DateTime(2026);

PrayerDefinition _definition(
  String name,
  int order, {
  required int fard,
  int before = 0,
  int after = 0,
  int witr = 0,
}) {
  return PrayerDefinition(
    id: 'def_$name',
    prayerName: name,
    displayNameKey: name,
    displayOrder: order,
    fardRakat: fard,
    sunnahBeforeRakat: before,
    sunnahAfterRakat: after,
    hasWitr: witr > 0,
    witrRakat: witr,
    isActive: true,
    createdAt: _createdAt,
    updatedAt: _createdAt,
  );
}

/// The app's default prayer definitions.
List<PrayerDefinition> sampleDefinitions() => [
  _definition('fajr', 1, fard: 2, before: 2),
  _definition('dhuhr', 2, fard: 4, before: 4, after: 2),
  _definition('asr', 3, fard: 4),
  _definition('maghrib', 4, fard: 3, after: 2),
  _definition('isha', 5, fard: 4, after: 2, witr: 3),
];

/// A snapshot shaped like the template the app exports (theme + static texts).
PrayerWidgetSnapshot sampleSnapshotTemplate(String localeCode) {
  return PrayerWidgetSnapshot(
    localeCode: localeCode,
    themeMode: 'iamDark',
    isCurrentFardActive: false,
    currentPrayerKey: '',
    currentPrayerLabel: 'Prayer',
    currentPrayerStartText: '--',
    currentPrayerEndText: '--',
    nextPrayerKey: '',
    nextPrayerLabel: '',
    nextPrayerTimeText: '',
    nextPrayerPrefix: 'Next prayer',
    nextPrayerText: '',
    fardCompactActionLabel: 'I prayed',
    fardCompactCompletedLabel: 'Fard ✓',
    openPrayerCompactLabel: 'Open Prayer',
    nextPrayerCompactPrefix: 'Next',
    timeRemainingPrefix: 'Remaining',
    fardActionLabel: 'Open prayer',
    undoLabel: 'Undo',
    openAppLabel: 'Open prayer',
    currentParts: const [],
    prayers: const [],
    todayFardStatuses: const [],
    missedPrayersText: '',
    snapshotDateIso: '2026-10-14',
    lastUpdatedIso: '2026-10-14T09:00:00.000',
  );
}
