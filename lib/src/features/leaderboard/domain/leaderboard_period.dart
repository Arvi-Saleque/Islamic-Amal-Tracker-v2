import '../../../core/utils/hijri_calendar.dart';
import '../../prayer/domain/prayer_gender.dart';

/// The boards (supabase/migrations/0087): brothers by points, sisters by per
/// cent, and Rijalul Fajr (brothers only). A brother never sees the sisters'
/// boards and a sister never sees the brothers'.
enum LeaderboardBoard {
  brothers('brothers'),
  sisters('sisters'),
  fajr('fajr');

  const LeaderboardBoard(this.value);

  /// The server's name.
  final String value;
}

/// The boards of [gender], main board first; none before ভাই / বোন is
/// chosen.
List<LeaderboardBoard> boardsFor(PrayerGender? gender) => switch (gender) {
  PrayerGender.male => const [LeaderboardBoard.brothers, LeaderboardBoard.fajr],
  PrayerGender.female => const [LeaderboardBoard.sisters],
  null => const [],
};

/// Who sees the member on the boards.
enum LeaderboardMode {
  /// Ranked for themselves only; nobody else sees them (the default).
  self('self'),

  /// Shown with a random code instead of a name.
  anon('anon'),

  /// Shown with their challenge name.
  handle('handle');

  const LeaderboardMode(this.value);

  final String value;

  static LeaderboardMode fromValue(String? value) => values.firstWhere(
    (mode) => mode.value == value,
    orElse: () => LeaderboardMode.self,
  );
}

/// The boards' periods.
enum LeaderboardPeriod { week, month, hijriMonth, allTime }

/// The first day the boards count (the server's `start_date`; it clamps
/// anyway).
final leaderboardStartDate = DateTime(2026, 12, 19);

/// The Saturday that starts [day]'s week (the boards' week is Saturday to
/// Friday; every Saturday everyone starts from zero).
DateTime leaderboardWeekStart(DateTime day) {
  final d = DateTime(day.year, day.month, day.day);
  // DateTime.weekday: Monday 1 .. Sunday 7; Saturday is 6.
  return d.subtract(Duration(days: (d.weekday + 1) % 7));
}

/// The one Hijri calendar the boards use, so every member's "this Hijri
/// month" is the same days: Umm al-Qura with Bangladesh's offset.
int get leaderboardHijriOffset =>
    HijriCalendar.autoOffsetForTimeZone('Asia/Dhaka');

/// The first and last day of [period] around [today] (the last day is
/// today: a period is never in the future).
({DateTime from, DateTime to}) leaderboardRange(
  LeaderboardPeriod period,
  DateTime today,
) {
  final to = DateTime(today.year, today.month, today.day);
  final from = switch (period) {
    LeaderboardPeriod.week => leaderboardWeekStart(to),
    LeaderboardPeriod.month => DateTime(to.year, to.month),
    LeaderboardPeriod.hijriMonth => _hijriMonthStart(to),
    LeaderboardPeriod.allTime => leaderboardStartDate,
  };
  return (from: from, to: to);
}

DateTime _hijriMonthStart(DateTime day) {
  final offset = leaderboardHijriOffset;
  final (year, month, _) = HijriCalendar.fromGregorian(day, offsetDays: offset);
  var start = day;
  for (var i = 0; i < 31; i++) {
    final previous = start.subtract(const Duration(days: 1));
    final (y, m, _) = HijriCalendar.fromGregorian(previous, offsetDays: offset);
    if (y != year || m != month) break;
    start = previous;
  }
  return start;
}

/// The Hijri (year, month) of [day] on the boards' calendar.
(int year, int month) leaderboardHijriMonth(DateTime day) {
  final (year, month, _) = HijriCalendar.fromGregorian(
    day,
    offsetDays: leaderboardHijriOffset,
  );
  return (year, month);
}
