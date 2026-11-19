import '../../prayer/data/prayer_time_models.dart';

/// What a plan block's start or end is tied to: a fixed clock time or the
/// start of a prayer (plus an offset), so prayer-tied blocks move with the
/// prayer times every day.
enum PlanAnchor {
  fixed('fixed'),
  fajr('fajr'),
  sunrise('sunrise'),
  dhuhr('dhuhr'),
  asr('asr'),
  maghrib('maghrib'),
  isha('isha');

  const PlanAnchor(this.value);

  final String value;

  bool get isPrayer => this != PlanAnchor.fixed;

  static PlanAnchor fromValue(String? value) {
    for (final anchor in PlanAnchor.values) {
      if (anchor.value == value) return anchor;
    }
    return PlanAnchor.fixed;
  }
}

/// One end of a block. For [PlanAnchor.fixed], [minutes] is the minute of
/// the day (0..1439); for a prayer it is the offset from the prayer's start
/// (negative = before).
class PlanTimePoint {
  const PlanTimePoint({required this.anchor, required this.minutes});

  final PlanAnchor anchor;
  final int minutes;

  /// The start of the night's last third (Maghrib to Fajr in three),
  /// Tahajjud's default start. Stored as Fajr minus a whole day, a value
  /// no real time uses (the server accepts -1440..2880), so a stored
  /// Tahajjud keeps following the season. Resolved by
  /// [PrayerMinutes.minuteOf].
  static const nightLastThird = PlanTimePoint(
    anchor: PlanAnchor.fajr,
    minutes: -1440,
  );

  bool get isNightLastThird => this == nightLastThird;

  @override
  bool operator ==(Object other) =>
      other is PlanTimePoint &&
      other.anchor == anchor &&
      other.minutes == minutes;

  @override
  int get hashCode => Object.hash(anchor, minutes);
}

/// Prayer start times of one day as minutes after that day's 00:00 on the
/// prayer location's clock.
class PrayerMinutes {
  const PrayerMinutes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  factory PrayerMinutes.fromDaily(DailyPrayerTimes times) {
    int m(int hour, int minute) => hour * 60 + minute;
    return PrayerMinutes(
      fajr: m(times.fajr.hour, times.fajr.minute),
      sunrise: m(times.sunrise.hour, times.sunrise.minute),
      dhuhr: m(times.dhuhr.hour, times.dhuhr.minute),
      asr: m(times.asr.hour, times.asr.minute),
      maghrib: m(times.maghrib.hour, times.maghrib.minute),
      isha: m(times.isha.hour, times.isha.minute),
    );
  }

  /// Used while no prayer location is set up (the timeline says so).
  static const fallback = PrayerMinutes(
    fajr: 5 * 60,
    sunrise: 6 * 60 + 15,
    dhuhr: 13 * 60,
    asr: 16 * 60 + 30,
    maghrib: 18 * 60,
    isha: 19 * 60 + 30,
  );

  final int fajr;
  final int sunrise;
  final int dhuhr;
  final int asr;
  final int maghrib;
  final int isha;

  /// Minutes from the start of the night's last third to Fajr: the night
  /// (Maghrib to Fajr) in three, rounded to 5 minutes.
  int get nightLastThirdBeforeFajr {
    final night = 1440 - maghrib + fajr;
    return (night / 15).round() * 5;
  }

  /// Minute of the day of [point]: its clock time, or its prayer plus the
  /// offset ([PlanTimePoint.nightLastThird] is that many minutes before
  /// Fajr).
  int minuteOf(PlanTimePoint point) {
    if (point.isNightLastThird) return fajr - nightLastThirdBeforeFajr;
    return point.anchor == PlanAnchor.fixed
        ? point.minutes
        : of(point.anchor) + point.minutes;
  }

  int of(PlanAnchor anchor) => switch (anchor) {
    PlanAnchor.fixed => 0,
    PlanAnchor.fajr => fajr,
    PlanAnchor.sunrise => sunrise,
    PlanAnchor.dhuhr => dhuhr,
    PlanAnchor.asr => asr,
    PlanAnchor.maghrib => maghrib,
    PlanAnchor.isha => isha,
  };
}

/// A block's time on one day, in minutes after that day's 00:00. [end] is
/// always after [start] and may pass 1440 (the block runs past midnight).
class PlanBlockSpan {
  const PlanBlockSpan(this.start, this.end) : assert(end > start);

  final int start;
  final int end;

  int get durationMinutes => end - start;

  bool contains(int minute) => minute >= start && minute < end;

  bool overlaps(PlanBlockSpan other) => start < other.end && other.start < end;

  @override
  bool operator ==(Object other) =>
      other is PlanBlockSpan && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'PlanBlockSpan($start-$end)';
}

int _minuteOf(PlanTimePoint point, PrayerMinutes prayers) =>
    prayers.minuteOf(point);

/// Where a block falls on a day. An end at or before the start is read as
/// the next day's time, taken from [tomorrow]'s prayer times (e.g. "23:00 to
/// Fajr" ends at tomorrow's Fajr).
PlanBlockSpan resolvePlanBlockSpan({
  required PlanTimePoint start,
  required PlanTimePoint end,
  required PrayerMinutes today,
  required PrayerMinutes tomorrow,
}) {
  final startMinute = _minuteOf(start, today);
  var endMinute = _minuteOf(end, today);
  if (endMinute <= startMinute) {
    endMinute = 1440 + _minuteOf(end, tomorrow);
  }
  if (endMinute <= startMinute) endMinute = startMinute + 1;
  return PlanBlockSpan(startMinute, endMinute);
}

/// Which days a block repeats on. [weekdays] uses [DateTime.weekday] values
/// (Monday 1 .. Sunday 7). [onDate] makes it a one-off block.
class PlanRepeat {
  const PlanRepeat({this.weekdays = everyDay, this.onDate});

  static const everyDay = {1, 2, 3, 4, 5, 6, 7};

  /// Bangladesh work week: every day except Friday.
  static const exceptFriday = {1, 2, 3, 4, 6, 7};

  final Set<int> weekdays;
  final DateTime? onDate;

  bool occursOn(DateTime day) {
    final date = onDate;
    if (date != null) {
      return date.year == day.year &&
          date.month == day.month &&
          date.day == day.day;
    }
    return weekdays.contains(day.weekday);
  }

  /// Stored as a 7-bit mask, bit 0 = Monday.
  int get mask {
    var value = 0;
    for (final weekday in weekdays) {
      if (weekday >= 1 && weekday <= 7) value |= 1 << (weekday - 1);
    }
    return value;
  }

  static Set<int> weekdaysFromMask(int mask) => {
    for (var weekday = 1; weekday <= 7; weekday++)
      if (mask & (1 << (weekday - 1)) != 0) weekday,
  };
}

/// The five fard prayers as fixed spots on the timeline. Each takes
/// [prayerMinutes] from its start; Friday's Dhuhr is Jumu'ah and takes
/// [jumuahMinutes].
class PrayerSpot {
  const PrayerSpot({required this.prayer, required this.span});

  /// 'fajr', 'dhuhr', 'jumuah', 'asr', 'maghrib' or 'isha'.
  final String prayer;
  final PlanBlockSpan span;
}

List<PrayerSpot> prayerSpotsFor(
  PrayerMinutes prayers, {
  required bool isFriday,
  int prayerMinutes = 20,
  int jumuahMinutes = 60,
}) {
  PrayerSpot spot(String name, int start, int length) =>
      PrayerSpot(prayer: name, span: PlanBlockSpan(start, start + length));
  return [
    spot('fajr', prayers.fajr, prayerMinutes),
    isFriday
        ? spot('jumuah', prayers.dhuhr, jumuahMinutes)
        : spot('dhuhr', prayers.dhuhr, prayerMinutes),
    spot('asr', prayers.asr, prayerMinutes),
    spot('maghrib', prayers.maghrib, prayerMinutes),
    spot('isha', prayers.isha, prayerMinutes),
  ];
}

/// The prayers a block runs into (for the overlap warning).
List<String> prayersOverlapping(PlanBlockSpan span, List<PrayerSpot> spots) => [
  for (final spot in spots)
    if (spot.span.overlaps(span)) spot.prayer,
];
