import 'dhikr_interval_settings.dart';

/// One Durood/Istighfar reminder of the day on iOS: a clock time and the
/// kinds that ring together at it.
class DhikrIosSlot {
  const DhikrIosSlot({required this.minuteOfDay, required this.kinds});

  /// 0..1439 on the phone's clock.
  final int minuteOfDay;
  final List<DhikrIntervalKind> kinds;

  @override
  bool operator ==(Object other) =>
      other is DhikrIosSlot &&
      other.minuteOfDay == minuteOfDay &&
      other.kinds.length == kinds.length &&
      [
        for (var i = 0; i < kinds.length; i++) other.kinds[i] == kinds[i],
      ].every((same) => same);

  @override
  int get hashCode => Object.hash(minuteOfDay, Object.hashAll(kinds));

  @override
  String toString() => 'DhikrIosSlot($minuteOfDay, $kinds)';
}

const _minutesPerDay = 24 * 60;

/// Nothing rings this close to the start of a prayer (its own reminder
/// rings then). Same value as `DhikrIntervalPlanner.kt`.
const dhikrPrayerGuardMinutes = 10;

/// Used when no location is known. Same value as `DhikrIntervalPlanner.kt`.
const dhikrFallbackFajrMinute = 5 * 60;

bool _inQuietSlot(DhikrQuietSlot slot, int minuteOfDay) {
  if (slot.startMinute == slot.endMinute) return false;
  if (slot.startMinute < slot.endMinute) {
    return minuteOfDay >= slot.startMinute && minuteOfDay < slot.endMinute;
  }
  return minuteOfDay >= slot.startMinute || minuteOfDay < slot.endMinute;
}

/// The clock times one kind rings at on a day: from Fajr, every interval
/// minutes, until the sleep time (after midnight when it is at or before
/// Fajr), without quiet slots and the minutes around a prayer start. The
/// rules of `DhikrIntervalPlanner.occurrences`, in day order (a time past
/// midnight comes last).
List<int> dhikrOccurrenceMinutes(
  DhikrIntervalSettings settings, {
  required int fajrMinute,
  List<int> prayerStartMinutes = const [],
}) {
  if (!settings.enabled) return const [];
  final step = DhikrIntervalSettings.clampInterval(settings.intervalMinutes);
  var end = settings.endMinute.clamp(0, _minutesPerDay - 1);
  if (end <= fajrMinute) end += _minutesPerDay;

  final result = <int>[];
  for (var at = fajrMinute + step; at <= end; at += step) {
    final minuteOfDay = at % _minutesPerDay;
    if (settings.quietSlots.any((slot) => _inQuietSlot(slot, minuteOfDay))) {
      continue;
    }
    if (prayerStartMinutes.any(
      (start) => (at - start).abs() < dhikrPrayerGuardMinutes,
    )) {
      continue;
    }
    result.add(minuteOfDay);
  }
  return result;
}

/// The day's reminders of every kind in [settings]: kinds at the same
/// minute ring as one. iOS gives the reminders [limit] places (each is a
/// daily repeating notification), so a day with more is thinned out evenly;
/// the first and the last of the day always stay.
List<DhikrIosSlot> planDhikrIosSlots(
  List<DhikrIntervalSettings> settings, {
  required int fajrMinute,
  List<int> prayerStartMinutes = const [],
  required int limit,
}) {
  final byMinute = <int, Set<DhikrIntervalKind>>{};
  for (final kindSettings in settings) {
    for (final minute in dhikrOccurrenceMinutes(
      kindSettings,
      fajrMinute: fajrMinute,
      prayerStartMinutes: prayerStartMinutes,
    )) {
      byMinute.putIfAbsent(minute, () => {}).add(kindSettings.kind);
    }
  }
  // Day order: minutes after Fajr first, the ones past midnight last.
  int sinceFajr(int minute) =>
      (minute - fajrMinute + _minutesPerDay) % _minutesPerDay;
  final minutes = byMinute.keys.toList()
    ..sort((a, b) => sinceFajr(a).compareTo(sinceFajr(b)));

  DhikrIosSlot slotAt(int minute) => DhikrIosSlot(
    minuteOfDay: minute,
    kinds: [
      for (final kind in DhikrIntervalKind.values)
        if (byMinute[minute]!.contains(kind)) kind,
    ],
  );

  if (limit <= 0) return const [];
  if (minutes.length <= limit) return [for (final m in minutes) slotAt(m)];
  if (limit == 1) return [slotAt(minutes.first)];
  final picked = <int>{
    for (var i = 0; i < limit; i++)
      ((i * (minutes.length - 1)) / (limit - 1)).round(),
  };
  return [
    for (var i = 0; i < minutes.length; i++)
      if (picked.contains(i)) slotAt(minutes[i]),
  ];
}
