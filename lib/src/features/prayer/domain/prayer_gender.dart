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

/// Synced app setting: "1" splits the jamaat into takbir-e-ula and masbuq
/// (a man only; off by default, user's decision J3).
const prayerJamaatSplitSettingKey = 'prayer.jamaat_split';

PrayerGender? prayerGenderFromValue(String? value) {
  for (final gender in PrayerGender.values) {
    if (gender.value == value) return gender;
  }
  return null;
}

/// One way of marking a fard prayed, as a button on the prayer page and the
/// widgets.
enum FardMark {
  /// In congregation (the split off).
  jamaah('fard_jamaah'),

  /// In congregation from the first takbir, or no rakat missed (split on).
  takbirUla('fard_takbir_ula'),

  /// In congregation, at least one rakat missed (split on).
  masbuq('fard_masbuq'),

  /// On time, alone (a woman: on time, congregation does not apply).
  awal('fard_awal'),

  /// Late, still within its time.
  late('fard_late');

  const FardMark(this.widgetType);

  /// The widget's part type for this button.
  final String widgetType;
}

/// The marks offered on the prayer page, in order. A woman has no
/// congregation button; with the split on, a man has two.
List<FardMark> fardMarksFor(PrayerGender? gender, {bool split = false}) =>
    switch (gender) {
      PrayerGender.female => const [FardMark.awal, FardMark.late],
      _ when split => const [
        FardMark.takbirUla,
        FardMark.masbuq,
        FardMark.awal,
        FardMark.late,
      ],
      _ => const [FardMark.jamaah, FardMark.awal, FardMark.late],
    };

/// The widgets' buttons (at most three). With the split on: takbir-e-ula,
/// masbuq, awal; "late" stays in the app (J3).
List<FardMark> widgetFardMarksFor(PrayerGender? gender, {bool split = false}) {
  final marks = fardMarksFor(gender, split: split);
  return marks.length > 3 ? marks.take(3).toList() : marks;
}

/// The split only applies to a man (or someone who has not answered).
bool jamaatSplitApplies(PrayerGender? gender, bool splitSetting) =>
    splitSetting && gender != PrayerGender.female;

/// In congregation, either kind.
bool isCongregationStatus(String jamaatStatus) =>
    jamaatStatus == JamaatStatus.congregation.value ||
    jamaatStatus == JamaatStatus.congregationMasbuq.value;

/// "ছাড়" (excused): not for men.
bool excusedAllowedFor(PrayerGender? gender) => gender != PrayerGender.male;

/// Jumu'ah tracking: not for women.
bool jumuahAllowedFor(PrayerGender? gender) => gender != PrayerGender.female;

/// Whether Friday's Dhuhr is Jumu'ah for this person (the owner,
/// 2026-12-11: "for a brother it must be Jumu'ah everywhere on Friday").
/// A brother always; a sister never; not answered yet: the "Jumu'ah on
/// Friday" switch decides, as before.
bool jumuahActiveFor(PrayerGender? gender, {required bool trackingSetting}) =>
    switch (gender) {
      PrayerGender.male => true,
      PrayerGender.female => false,
      null => trackingSetting,
    };

/// Whether [date]'s Dhuhr is Jumu'ah (a Friday with [jumuahActive]).
bool isJumuahOn(DateTime date, {required bool jumuahActive}) =>
    jumuahActive && date.weekday == DateTime.friday;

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
  // A woman has no congregation button; one from an old widget counts as
  // awal.
  final female = gender == PrayerGender.female;
  return switch (mark) {
    FardMark.jamaah || FardMark.takbirUla => (
      punctuality: PunctualityStatus.onTime,
      jamaat: female ? JamaatStatus.notApplicable : JamaatStatus.congregation,
    ),
    FardMark.masbuq => (
      punctuality: PunctualityStatus.onTime,
      jamaat: female
          ? JamaatStatus.notApplicable
          : JamaatStatus.congregationMasbuq,
    ),
    FardMark.awal => (punctuality: PunctualityStatus.onTime, jamaat: alone),
    FardMark.late => (
      punctuality: PunctualityStatus.lateWithinTime,
      jamaat: alone,
    ),
  };
}

/// Which mark a prayed fard shows as selected ([split]: the page offers
/// takbir-e-ula and masbuq; without it both show as "jamaat").
FardMark? fardMarkOf({
  required String fardStatus,
  required String punctualityStatus,
  required String jamaatStatus,
  bool split = false,
}) {
  if (fardStatus != FardStatus.prayed.value) return null;
  if (punctualityStatus == PunctualityStatus.lateWithinTime.value) {
    return FardMark.late;
  }
  if (jamaatStatus == JamaatStatus.congregation.value) {
    return split ? FardMark.takbirUla : FardMark.jamaah;
  }
  if (jamaatStatus == JamaatStatus.congregationMasbuq.value) {
    return split ? FardMark.masbuq : FardMark.jamaah;
  }
  return FardMark.awal;
}
