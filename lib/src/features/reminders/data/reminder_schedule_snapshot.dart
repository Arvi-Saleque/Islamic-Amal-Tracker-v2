import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../../../core/database/app_database.dart';

/// The "when" columns of a reminder rule, so a schedule can be put aside
/// and restored later (the core prayer reminders while they follow the
/// jamaat time, see `jamaah_core_reminders.dart`).
class ReminderScheduleSnapshot {
  const ReminderScheduleSnapshot({
    required this.scheduleType,
    this.hour,
    this.minute,
    this.fixedTimeMinutes,
    this.daysOfWeek,
    this.repeatDays,
    this.prayerName,
    this.anchorPrayer,
    this.offsetMinutes,
    this.anchorOffset,
  });

  factory ReminderScheduleSnapshot.of(ReminderRule rule) =>
      ReminderScheduleSnapshot(
        scheduleType: rule.scheduleType,
        hour: rule.hour,
        minute: rule.minute,
        fixedTimeMinutes: rule.fixedTimeMinutes,
        daysOfWeek: rule.daysOfWeek,
        repeatDays: rule.repeatDays,
        prayerName: rule.prayerName,
        anchorPrayer: rule.anchorPrayer,
        offsetMinutes: rule.offsetMinutes,
        anchorOffset: rule.anchorOffset,
      );

  /// Before or after the jamaat of [prayer], [minutes] away.
  factory ReminderScheduleSnapshot.jamaah(
    String prayer,
    int minutes, {
    bool before = true,
  }) => ReminderScheduleSnapshot(
    scheduleType: before ? 'before_jamaah' : 'after_jamaah',
    prayerName: prayer,
    anchorPrayer: prayer,
    offsetMinutes: minutes,
    anchorOffset: minutes,
  );

  final String scheduleType;
  final int? hour;
  final int? minute;
  final int? fixedTimeMinutes;
  final String? daysOfWeek;
  final String? repeatDays;
  final String? prayerName;
  final String? anchorPrayer;
  final int? offsetMinutes;
  final int? anchorOffset;

  bool get isJamaah =>
      scheduleType == 'before_jamaah' || scheduleType == 'after_jamaah';

  bool get isFixedTime => scheduleType == 'fixed_time';

  /// [rule] with these "when" columns and nothing else changed.
  ReminderRule applyTo(ReminderRule rule) => rule.copyWith(
    scheduleType: scheduleType,
    hour: Value(hour),
    minute: Value(minute),
    fixedTimeMinutes: Value(fixedTimeMinutes),
    daysOfWeek: Value(daysOfWeek),
    repeatDays: Value(repeatDays),
    prayerName: Value(prayerName),
    anchorPrayer: Value(anchorPrayer),
    offsetMinutes: Value(offsetMinutes),
    anchorOffset: Value(anchorOffset),
  );

  String encode() => jsonEncode({
    'scheduleType': scheduleType,
    'hour': hour,
    'minute': minute,
    'fixedTimeMinutes': fixedTimeMinutes,
    'daysOfWeek': daysOfWeek,
    'repeatDays': repeatDays,
    'prayerName': prayerName,
    'anchorPrayer': anchorPrayer,
    'offsetMinutes': offsetMinutes,
    'anchorOffset': anchorOffset,
  });

  /// Null when [raw] is missing or not a snapshot.
  static ReminderScheduleSnapshot? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map || json['scheduleType'] is! String) return null;
      int? i(String key) => (json[key] as num?)?.toInt();
      return ReminderScheduleSnapshot(
        scheduleType: json['scheduleType'] as String,
        hour: i('hour'),
        minute: i('minute'),
        fixedTimeMinutes: i('fixedTimeMinutes'),
        daysOfWeek: json['daysOfWeek'] as String?,
        repeatDays: json['repeatDays'] as String?,
        prayerName: json['prayerName'] as String?,
        anchorPrayer: json['anchorPrayer'] as String?,
        offsetMinutes: i('offsetMinutes'),
        anchorOffset: i('anchorOffset'),
      );
    } catch (_) {
      return null;
    }
  }
}
