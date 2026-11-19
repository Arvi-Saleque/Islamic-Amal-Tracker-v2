import 'day_plan.dart';
import 'plan_block_time.dart';

/// When a block's reminder rings, in the same terms as a block end: a fixed
/// clock minute, or minutes from a prayer's start (negative = before).
/// Mapped to and from the reminder rule in the presentation layer.
class BlockReminderTime {
  const BlockReminderTime(this.anchor, this.minutes);

  final PlanAnchor anchor;
  final int minutes;

  @override
  bool operator ==(Object other) =>
      other is BlockReminderTime &&
      other.anchor == anchor &&
      other.minutes == minutes;

  @override
  int get hashCode => Object.hash(anchor, minutes);

  @override
  String toString() => 'BlockReminderTime(${anchor.value} $minutes)';
}

/// [start] as a reminder can ring at it. A reminder can't move with the
/// night's last third, so Tahajjud's default start rings at a fixed time
/// before Fajr (a usual night's third).
PlanTimePoint blockReminderStartPoint(PlanTimePoint start) =>
    start.isNightLastThird
    ? PlanTimePoint(
        anchor: PlanAnchor.fajr,
        minutes: -PrayerMinutes.fallback.nightLastThirdBeforeFajr,
      )
    : start;

/// How many minutes before [start] the reminder rings (negative = after),
/// or null when the reminder is tied to something else than the block start
/// (the user moved it to another prayer, say), so it can't follow the block.
int? blockReminderLead(PlanTimePoint blockStart, BlockReminderTime reminder) {
  final start = blockReminderStartPoint(blockStart);
  if (start.anchor != reminder.anchor) return null;
  final difference = start.minutes - reminder.minutes;
  if (start.anchor == PlanAnchor.fixed) {
    // Clock minutes wrap: 00:05 is 10 minutes after 23:55.
    return (difference + 720) % 1440 - 720;
  }
  return difference;
}

/// The reminder time [lead] minutes before [start] (after, when negative).
BlockReminderTime blockReminderAt(PlanTimePoint blockStart, int lead) {
  final start = blockReminderStartPoint(blockStart);
  if (start.anchor == PlanAnchor.fixed) {
    return BlockReminderTime(PlanAnchor.fixed, (start.minutes - lead) % 1440);
  }
  return BlockReminderTime(start.anchor, start.minutes - lead);
}

/// Weekdays (Monday 1 .. Sunday 7) a fixed-time reminder of [rule] rings
/// on; empty means every day, as the reminder system stores it. Reminders
/// tied to a prayer have no weekday choice and ring every day.
List<int> blockReminderWeekdays(PlanBlockRule rule) {
  if (rule.start.anchor != PlanAnchor.fixed) return const [];
  final days = rule.repeat.weekdays.toList()..sort();
  return days.length == 7 ? const [] : days;
}

/// One-off blocks get no reminder (a reminder would repeat).
bool blockCanHaveReminder(PlanRepeat repeat) => repeat.onDate == null;
