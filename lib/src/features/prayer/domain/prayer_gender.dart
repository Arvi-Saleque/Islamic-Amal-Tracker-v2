import '../../../core/database/database_enums.dart';

// "ভাই / বোন" (2026-11-17, docs/notes/gender_jamaat_plan.md): the prayer
// page and the widgets offer what fits the person. Unknown (not answered
// yet, or "later") shows everything as before.

enum PrayerGender {
  male('male'),
  female('female');

  const PrayerGender(this.value);

  final String value;
}

/// Synced app setting: `male`, `female`, or none.
const prayerGenderSettingKey = 'profile.gender';

/// Synced app setting: "1" once the question was shown (answered or "later"),
/// so a phone that already had the app asks only once.
const prayerGenderAskedSettingKey = 'profile.gender_asked';

PrayerGender? prayerGenderFromValue(String? value) {
  for (final gender in PrayerGender.values) {
    if (gender.value == value) return gender;
  }
  return null;
}

/// One way of marking a fard prayed, as a button on the prayer page and the
/// widgets.
enum FardMark {
  /// In congregation.
  jamaah('fard_jamaah'),

  /// On time, alone (a woman: on time, congregation does not apply).
  awal('fard_awal'),

  /// Late, still within its time.
  late('fard_late');

  const FardMark(this.widgetType);

  /// The widget's part type for this button.
  final String widgetType;
}

/// The marks offered, in order. A woman has no congregation button.
List<FardMark> fardMarksFor(PrayerGender? gender) => switch (gender) {
  PrayerGender.female => const [FardMark.awal, FardMark.late],
  _ => const [FardMark.jamaah, FardMark.awal, FardMark.late],
};

/// "ছাড়" (excused): not for men.
bool excusedAllowedFor(PrayerGender? gender) => gender != PrayerGender.male;

/// Jumu'ah tracking: not for women.
bool jumuahAllowedFor(PrayerGender? gender) => gender != PrayerGender.female;

FardMark? fardMarkForWidgetType(String type) {
  for (final mark in FardMark.values) {
    if (mark.widgetType == type) return mark;
  }
  return null;
}

/// How [mark] is stored. A woman's prayer keeps `not_applicable` for the
/// congregation, so the record itself says how it scores (gender is never
/// read by the stats, and changing it later leaves past days alone).
({PunctualityStatus punctuality, JamaatStatus jamaat}) fardMarkStatuses(
  FardMark mark,
  PrayerGender? gender,
) {
  final alone = gender == PrayerGender.female
      ? JamaatStatus.notApplicable
      : JamaatStatus.alone;
  return switch (mark) {
    // A woman has no Jamaat button; one from an old widget counts as awal.
    FardMark.jamaah => (
      punctuality: PunctualityStatus.onTime,
      jamaat: gender == PrayerGender.female
          ? JamaatStatus.notApplicable
          : JamaatStatus.congregation,
    ),
    FardMark.awal => (punctuality: PunctualityStatus.onTime, jamaat: alone),
    FardMark.late => (
      punctuality: PunctualityStatus.lateWithinTime,
      jamaat: alone,
    ),
  };
}

/// Which mark a prayed fard shows as selected.
FardMark? fardMarkOf({
  required String fardStatus,
  required String punctualityStatus,
  required String jamaatStatus,
}) {
  if (fardStatus != FardStatus.prayed.value) return null;
  if (punctualityStatus == PunctualityStatus.lateWithinTime.value) {
    return FardMark.late;
  }
  if (jamaatStatus == JamaatStatus.congregation.value) return FardMark.jamaah;
  return FardMark.awal;
}
