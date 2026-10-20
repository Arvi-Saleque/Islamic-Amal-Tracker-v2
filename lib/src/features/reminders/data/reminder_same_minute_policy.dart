import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import 'reminder_repository.dart';

/// Fixed-time reminders that fall on the same minute should not all make a
/// sound. The one with the strongest alert keeps it (Strong > Gentle
/// full-screen > Gentle; on a tie the older rule); the others still post
/// their notification or full screen, but quietly.
///
/// A rule is only quieted when the louder rule covers every day it repeats
/// on, so it never loses its sound on a day the louder one does not fire.
/// Prayer-relative reminders move every day and are not part of this.

/// Hour and minute of a fixed-time rule, or `null` for other rules.
(int, int)? fixedReminderMinuteOf(ReminderRule rule) {
  if (rule.scheduleType != ReminderScheduleType.fixedTime.value) return null;
  final hour =
      rule.hour ??
      (rule.fixedTimeMinutes != null ? rule.fixedTimeMinutes! ~/ 60 : null);
  final minute =
      rule.minute ??
      (rule.fixedTimeMinutes != null ? rule.fixedTimeMinutes! % 60 : null);
  if (hour == null || minute == null) return null;
  return (hour, minute);
}

int reminderSoundRank(DeliveryMode mode) => switch (mode) {
  DeliveryMode.strongAlarm => 4,
  DeliveryMode.gentleFullScreen => 3,
  DeliveryMode.gentleBeep => 2,
  DeliveryMode.silentFullScreen => 1,
  DeliveryMode.silentNotification => 0,
};

List<int> _daysOf(ReminderRule rule) =>
    decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);

bool _isActiveFixed(ReminderRule rule) =>
    rule.isEnabled &&
    rule.deletedAt == null &&
    rule.scheduleType == ReminderScheduleType.fixedTime.value;

/// Whether [a] fires on every day [b] fires (empty = every day).
bool reminderDaysCover(List<int> a, List<int> b) {
  if (a.isEmpty) return true;
  if (b.isEmpty) return false;
  return b.every(a.contains);
}

/// Whether two rules can fire on a common day.
bool reminderDaysOverlap(List<int> a, List<int> b) {
  if (a.isEmpty || b.isEmpty) return true;
  return a.any(b.contains);
}

bool _outranks(ReminderRule a, ReminderRule b) {
  final rankA = reminderSoundRank(deliveryModeFromValue(a.deliveryMode));
  final rankB = reminderSoundRank(deliveryModeFromValue(b.deliveryMode));
  if (rankA != rankB) return rankA > rankB;
  final byAge = a.createdAt.compareTo(b.createdAt);
  if (byAge != 0) return byAge < 0;
  return a.id.compareTo(b.id) < 0;
}

/// The quiet mode [rule] should be scheduled with because a louder rule
/// already rings at the same minute, or `null` to keep its own mode.
DeliveryMode? sameMinuteQuietModeFor(
  ReminderRule rule,
  Iterable<ReminderRule> others,
) {
  final mode = deliveryModeFromValue(rule.deliveryMode);
  if (mode.isStrong || mode.isSilent) return null;
  final minute = fixedReminderMinuteOf(rule);
  if (minute == null) return null;
  final days = _daysOf(rule);

  for (final other in others) {
    if (other.id == rule.id || !_isActiveFixed(other)) continue;
    if (fixedReminderMinuteOf(other) != minute) continue;
    if (!reminderDaysCover(_daysOf(other), days)) continue;
    if (_outranks(other, rule)) {
      return mode.isFullScreen
          ? DeliveryMode.silentFullScreen
          : DeliveryMode.silentNotification;
    }
  }
  return null;
}

/// Other active fixed-time rules that ring at [hour]:[minute] on a day that
/// [days] also covers. Used to warn while creating or editing a reminder.
List<ReminderRule> sameMinuteFixedReminders({
  required Iterable<ReminderRule> rules,
  required int hour,
  required int minute,
  required List<int> days,
  String? excludeRuleId,
}) {
  return rules.where((rule) {
    if (rule.id == excludeRuleId || !_isActiveFixed(rule)) return false;
    if (fixedReminderMinuteOf(rule) != (hour, minute)) return false;
    return reminderDaysOverlap(_daysOf(rule), days);
  }).toList();
}
