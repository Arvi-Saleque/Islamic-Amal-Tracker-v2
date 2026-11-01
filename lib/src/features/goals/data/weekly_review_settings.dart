import 'dart:convert';

import '../../reminders/data/weekly_review_notifications.dart';
import '../domain/weekly_review_rules.dart';

/// The synced app setting of the weekly review.
const weeklyReviewSettingKey = 'weekly_review';

/// The review day and the notification (planner phase 2c). Defaults (user's
/// choice, 2026-11-01): Friday, notification on. A missing setting means
/// the defaults; nothing is written until the user changes something.
class WeeklyReviewSettings {
  const WeeklyReviewSettings({
    this.notify = true,
    this.day = DateTime.friday,
    this.minute = defaultMinute,
  });

  /// 9 pm.
  static const defaultMinute = 21 * 60;

  /// The notification on the review day.
  final bool notify;

  /// The review day (`DateTime.monday` .. `DateTime.sunday`); the week ends
  /// on it.
  final int day;

  /// Minutes after midnight of the notification.
  final int minute;

  static WeeklyReviewSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return const WeeklyReviewSettings();
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const WeeklyReviewSettings();
      final day = json['day'];
      final minute = json['minute'];
      return WeeklyReviewSettings(
        notify: json['notify'] != false,
        day: day is int && day >= 1 && day <= 7 ? day : DateTime.friday,
        minute: minute is int && minute >= 0 && minute < 24 * 60
            ? minute
            : defaultMinute,
      );
    } catch (_) {
      return const WeeklyReviewSettings();
    }
  }

  String encode() =>
      jsonEncode({'notify': notify, 'day': day, 'minute': minute});

  WeeklyReviewSettings copyWith({bool? notify, int? day, int? minute}) =>
      WeeklyReviewSettings(
        notify: notify ?? this.notify,
        day: day ?? this.day,
        minute: minute ?? this.minute,
      );

  @override
  bool operator ==(Object other) =>
      other is WeeklyReviewSettings &&
      other.notify == notify &&
      other.day == day &&
      other.minute == minute;

  @override
  int get hashCode => Object.hash(notify, day, minute);
}

String weeklyReviewDayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// How many review days ahead are scheduled (redone whenever the app runs).
const weeklyReviewNoticeWeeks = 2;

/// The notifications to schedule: one on each of the next review days at
/// the chosen time, while the setting is on, the user has any goal or task
/// (nobody else is asked to review) and that week's review is not finished
/// or put away ([closedWeeks] = week starts).
List<WeeklyReviewNotice> planWeeklyReviewNotices({
  required WeeklyReviewSettings settings,
  required DateTime now,
  required bool usesGoals,
  required Set<DateTime> closedWeeks,
  required String title,
  required String body,
}) {
  if (!settings.notify || !usesGoals) return const [];
  final notices = <WeeklyReviewNotice>[];
  var day = nextReviewDay(now, settings.day);
  for (var i = 0; i < weeklyReviewNoticeWeeks + 1; i++) {
    final at = DateTime(day.year, day.month, day.day, 0, settings.minute);
    final week = reviewWeekContaining(day, settings.day);
    if (at.isAfter(now) && !closedWeeks.contains(week.start)) {
      notices.add(
        WeeklyReviewNotice(
          weekStart: weeklyReviewDayKey(week.start),
          at: at,
          title: title,
          body: body,
        ),
      );
    }
    if (notices.length == weeklyReviewNoticeWeeks) break;
    day = DateTime(day.year, day.month, day.day + 7);
  }
  return notices;
}
