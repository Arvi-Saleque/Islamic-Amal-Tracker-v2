import '../../../../../core/database/database_enums.dart';
import '../../../../day_planner/domain/plan_block_time.dart';

/// Where an amal sits on the Amal page's sun path: the prayer its routine
/// time belongs to, or "any time" for an amal with no routine time.
enum AmalTimeGroup {
  fajr,
  dhuhr,
  asr,
  maghrib,
  isha,
  anytime;

  /// The routine times shown under this group, in day order.
  List<RoutineSlot> get slots => switch (this) {
    AmalTimeGroup.fajr => const [
      RoutineSlot.tahajjud,
      RoutineSlot.afterFajr,
      RoutineSlot.duha,
    ],
    AmalTimeGroup.dhuhr => const [RoutineSlot.afterDhuhr, RoutineSlot.friday],
    AmalTimeGroup.asr => const [RoutineSlot.afterAsr],
    AmalTimeGroup.maghrib => const [RoutineSlot.afterMaghrib],
    AmalTimeGroup.isha => const [
      RoutineSlot.afterIsha,
      RoutineSlot.beforeSleep,
    ],
    AmalTimeGroup.anytime => const [],
  };

  /// The five prayers, in day order (the dots on the path).
  static const prayers = [fajr, dhuhr, asr, maghrib, isha];

  static AmalTimeGroup ofSlot(RoutineSlot slot) => switch (slot) {
    RoutineSlot.tahajjud ||
    RoutineSlot.afterFajr ||
    RoutineSlot.duha => AmalTimeGroup.fajr,
    RoutineSlot.afterDhuhr || RoutineSlot.friday => AmalTimeGroup.dhuhr,
    RoutineSlot.afterAsr => AmalTimeGroup.asr,
    RoutineSlot.afterMaghrib => AmalTimeGroup.maghrib,
    RoutineSlot.afterIsha || RoutineSlot.beforeSleep => AmalTimeGroup.isha,
  };
}

/// The first routine time of a stored `routine_slot` value (an amal in
/// several routines is counted once, under its first time), or null.
RoutineSlot? amalFirstSlot(String? routineSlot) =>
    RoutineSlot.firstFromValue(routineSlot);

AmalTimeGroup amalTimeGroupOf(String? routineSlot) {
  final slot = amalFirstSlot(routineSlot);
  return slot == null ? AmalTimeGroup.anytime : AmalTimeGroup.ofSlot(slot);
}

/// The prayer whose time it is at [minute] (minutes after 00:00 on the
/// prayer location's clock). Before Fajr counts as Fajr (tahajjud).
AmalTimeGroup amalTimeGroupAt(int minute, PrayerMinutes prayers) {
  if (minute < prayers.dhuhr) return AmalTimeGroup.fajr;
  if (minute < prayers.asr) return AmalTimeGroup.dhuhr;
  if (minute < prayers.maghrib) return AmalTimeGroup.asr;
  if (minute < prayers.isha) return AmalTimeGroup.maghrib;
  return AmalTimeGroup.isha;
}

/// Where each prayer dot sits along the sun's arc (0 = Fajr at the dawn
/// end, 1 = the dusk end). Isha sits past the end, below the horizon.
double amalSunPathPosition(AmalTimeGroup group) => switch (group) {
  AmalTimeGroup.fajr => 0,
  AmalTimeGroup.dhuhr => 0.5,
  AmalTimeGroup.asr => 0.75,
  AmalTimeGroup.maghrib => 0.9,
  AmalTimeGroup.isha || AmalTimeGroup.anytime => 1,
};

/// The sun's place on the arc at [minute], between the dots of the prayers
/// around it; null at night (before Fajr or after Isha), when no sun shows.
double? amalSunPosition(int minute, PrayerMinutes prayers) {
  final stops = [
    (prayers.fajr, 0.0),
    (prayers.dhuhr, 0.5),
    (prayers.asr, 0.75),
    (prayers.maghrib, 0.9),
    (prayers.isha, 1.0),
  ];
  if (minute < stops.first.$1 || minute >= stops.last.$1) return null;
  for (var i = 0; i < stops.length - 1; i++) {
    final (fromMinute, fromT) = stops[i];
    final (toMinute, toT) = stops[i + 1];
    if (minute >= fromMinute && minute < toMinute) {
      final span = toMinute - fromMinute;
      if (span <= 0) return fromT;
      return fromT + (toT - fromT) * (minute - fromMinute) / span;
    }
  }
  return null;
}

/// Done and total of one group (amal, or dhikr/reading entries). The ring
/// fills by [fraction]: done/total, unless a page gives its own (Dhikr and
/// Reading: the average progress, so a half-done count shows).
class AmalGroupProgress {
  const AmalGroupProgress(this.done, this.total, {double? fraction})
    : _fraction = fraction;

  final int done;
  final int total;
  final double? _fraction;

  double get fraction =>
      (_fraction ?? (total == 0 ? 0 : done / total)).clamp(0.0, 1.0);
}
