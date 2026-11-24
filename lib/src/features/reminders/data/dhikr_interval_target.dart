import 'dhikr_interval_settings.dart';

/// Prayer times of one day for the Durood/Istighfar plan: Fajr starts the
/// reminders, and none rings close to another prayer's start. Same as
/// `DhikrDayAnchors` in `DhikrIntervalPlanner.kt`.
class DhikrDayAnchors {
  const DhikrDayAnchors({required this.fajr, this.prayerStarts = const []});

  /// Fajr at 5:00 when no location is known (as native code does).
  factory DhikrDayAnchors.fallback(DateTime date) =>
      DhikrDayAnchors(fajr: DateTime(date.year, date.month, date.day, 5));

  final DateTime fajr;
  final List<DateTime> prayerStarts;
}

/// No reminder rings within this many minutes of a prayer's start.
const dhikrIntervalPrayerGuardMinutes = 10;

/// Every reminder of [settings] whose window starts on [date]: from Fajr,
/// every interval, until the sleep time (on the next day when it is at or
/// before Fajr), without quiet slots and the minutes around a prayer start.
/// The Dart twin of `DhikrIntervalPlanner.occurrences`.
List<DateTime> dhikrIntervalOccurrences(
  DhikrIntervalSettings settings,
  DateTime date,
  DhikrDayAnchors anchors,
) {
  if (!settings.enabled) return const [];
  final fajr = DateTime(
    anchors.fajr.year,
    anchors.fajr.month,
    anchors.fajr.day,
    anchors.fajr.hour,
    anchors.fajr.minute,
  );
  var end = DateTime(
    date.year,
    date.month,
    date.day,
    (settings.endMinute ~/ 60).clamp(0, 23),
    (settings.endMinute % 60).clamp(0, 59),
  );
  if (!end.isAfter(fajr)) {
    end = DateTime(end.year, end.month, end.day + 1, end.hour, end.minute);
  }
  final step = DhikrIntervalSettings.clampInterval(settings.intervalMinutes);
  final result = <DateTime>[];
  var at = fajr.add(Duration(minutes: step));
  while (!at.isAfter(end)) {
    if (!_inQuietSlot(settings, at) && !_nearPrayerStart(anchors, at)) {
      result.add(at);
    }
    at = at.add(Duration(minutes: step));
  }
  return result;
}

bool _inQuietSlot(DhikrIntervalSettings settings, DateTime at) {
  final minute = at.hour * 60 + at.minute;
  for (final slot in settings.quietSlots) {
    final start = slot.startMinute;
    final end = slot.endMinute;
    if (start == end) continue;
    final inside = start < end
        ? minute >= start && minute < end
        : minute >= start || minute < end;
    if (inside) return true;
  }
  return false;
}

bool _nearPrayerStart(DhikrDayAnchors anchors, DateTime at) {
  for (final start in anchors.prayerStarts) {
    if (at.difference(start).inMinutes.abs() <
        dhikrIntervalPrayerGuardMinutes) {
      return true;
    }
  }
  return false;
}

/// The day's reminder target of [settings] on [date]: the reminders ×
/// the count per tap. With a [ledger] for [date] (the settings changed that
/// day), what it planned before [DhikrIntervalDayLedger.from] plus the
/// reminders after it at today's count. With [pausedAt] ("Not today"), only
/// the reminders that rang before the pause. With [activeSince] (when this
/// phone started ringing the kind: installed, or turned on), none before it.
int dhikrIntervalDayTarget(
  DhikrIntervalSettings settings,
  DateTime date,
  DhikrDayAnchors anchors, {
  DhikrIntervalDayLedger? ledger,
  DateTime? pausedAt,
  DateTime? activeSince,
}) {
  final useLedger = ledger != null && ledger.isFor(date);
  var base = 0;
  var times = dhikrIntervalOccurrences(settings, date, anchors);
  if (activeSince != null) {
    times = times.where((at) => !at.isBefore(activeSince)).toList();
  }
  if (useLedger) {
    base = ledger.base;
    times = times.where((at) => !at.isBefore(ledger.from)).toList();
  }
  if (pausedAt != null) {
    times = times.where((at) => !at.isAfter(pausedAt)).toList();
  }
  return base + times.length * settings.countPerTap;
}

/// The ledger to store when the settings change from [before] at [now] on
/// [date]: what [before] planned up to [now] (with the day's earlier
/// ledger, if any), so today's target keeps those reminders at their count.
/// Reminders before [activeSince] never rang on this phone and are left out
/// (a change made soon after install counted the whole day from Fajr: "আজ
/// ৩০৫ বার" for 9 reminders; QA 2026-11-24).
DhikrIntervalDayLedger dhikrIntervalLedgerAt({
  required DhikrIntervalSettings before,
  required DhikrIntervalDayLedger? previous,
  required DateTime date,
  required DateTime now,
  required DhikrDayAnchors anchors,
  DateTime? activeSince,
}) {
  final usePrevious = previous != null && previous.isFor(date);
  var base = usePrevious ? previous.base : 0;
  final rung = dhikrIntervalOccurrences(before, date, anchors).where(
    (at) =>
        at.isBefore(now) &&
        (!usePrevious || !at.isBefore(previous.from)) &&
        (activeSince == null || !at.isBefore(activeSince)),
  );
  base += rung.length * before.countPerTap;
  return DhikrIntervalDayLedger(
    date: DateTime(date.year, date.month, date.day),
    base: base,
    from: now,
  );
}
