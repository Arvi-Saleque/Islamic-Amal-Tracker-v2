import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../utils/app_date_utils.dart';

/// Counts of one day on this phone, sent once a day (user's decision,
/// 2026-11-27): which prayers were marked and how, which amal were done,
/// how many dhikr and how much reading. No name, email or device id: the
/// install is a random id kept on this phone. Signed in or not, the same.
///
/// The day's report is null when nothing was marked that day.
Future<Map<String, Object?>?> buildUsageDayReport(
  AppDatabase db,
  DateTime day,
) async {
  final date = AppDateUtils.dateOnly(day);

  final prayers = <String, Object?>{};
  final prayerRows =
      await (db.select(db.prayerLogs)..where(
            (log) => log.prayerDate.equalsValue(date) & log.deletedAt.isNull(),
          ))
          .get();
  for (final log in prayerRows) {
    // On Friday the Dhuhr row carries Jumu'ah, its fard left unmarked.
    final jumuah = log.isJumuah && log.jumuahStatus != 'not_marked';
    if (log.fardStatus == 'not_marked' && !jumuah) continue;
    prayers[log.prayerName] = {
      'fard': log.fardStatus,
      'jamaat': log.jamaatStatus,
      if (jumuah) 'jumuah': log.jumuahStatus,
    };
  }

  final titles = {
    for (final item in await db.select(db.trackerItems).get())
      item.id: item.title,
  };
  String titleOf(String itemId) => titles[itemId] ?? '?';

  final amal = <String, int>{};
  final amalRows =
      await (db.select(db.dailyAmalLogs)..where(
            (log) =>
                log.logDate.equalsValue(date) &
                log.deletedAt.isNull() &
                log.isCompleted.equals(true),
          ))
          .get();
  for (final log in amalRows) {
    final title = titleOf(log.trackerItemId);
    amal[title] = (amal[title] ?? 0) + 1;
  }

  final dhikr = <String, int>{};
  final dhikrRows =
      await (db.select(db.dhikrLogs)..where(
            (log) =>
                log.logDate.equalsValue(date) &
                log.deletedAt.isNull() &
                log.completedCount.isBiggerThanValue(0),
          ))
          .get();
  for (final log in dhikrRows) {
    final title = titleOf(log.trackerItemId);
    dhikr[title] = (dhikr[title] ?? 0) + log.completedCount;
  }

  final reading = <String, Object?>{};
  final readingRows =
      await (db.select(db.readingLogs)..where(
            (log) =>
                log.logDate.equalsValue(date) &
                log.deletedAt.isNull() &
                log.completedValue.isBiggerThanValue(0),
          ))
          .get();
  for (final log in readingRows) {
    final title = titleOf(log.trackerItemId);
    final previous = reading[title] as Map<String, Object?>?;
    reading[title] = {
      'value': ((previous?['value'] as num?) ?? 0) + log.completedValue,
      'unit': log.unit,
    };
  }

  if (prayers.isEmpty && amal.isEmpty && dhikr.isEmpty && reading.isEmpty) {
    return null;
  }
  return {
    'day': _ymd(date),
    'prayers': prayers,
    'amal': amal,
    'dhikr': dhikr,
    'reading': reading,
  };
}

/// Sends the days not sent yet, up to [maxDaysBack] before today, oldest
/// first. Today is never sent (it is not over). A day that fails stops the
/// run and is tried again at the next app start; an empty day is skipped.
class UsageReporter {
  UsageReporter({
    required this.db,
    required this.prefs,
    required this.send,
    required this.now,
    required this.appVersion,
    required this.locale,
    required this.signedIn,
    this.gender,
    this.usageOf,
    this.forgetUsage,
  });

  static const installIdKey = 'usage.install_id';
  static const lastReportedDayKey = 'usage.last_reported_day';
  static const maxDaysBack = 7;

  final AppDatabase db;
  final SharedPreferences prefs;
  final Future<void> Function(Map<String, Object?> report) send;
  final DateTime Function() now;
  final String appVersion;
  final String locale;
  final bool signedIn;

  /// "male" / "female" from the app's brother/sister question, or null.
  final String? gender;

  /// The day's time in the app (usage_time_tracker.dart), and forgetting it
  /// once sent.
  final Map<String, Object?>? Function(DateTime day)? usageOf;
  final Future<void> Function(DateTime day)? forgetUsage;

  String get installId {
    final saved = prefs.getString(installIdKey);
    if (saved != null && saved.isNotEmpty) return saved;
    final created = const Uuid().v4();
    prefs.setString(installIdKey, created);
    return created;
  }

  Future<int> reportPendingDays() async {
    final today = AppDateUtils.dateOnly(now());
    final earliest = DateTime(today.year, today.month, today.day - maxDaysBack);
    final last = DateTime.tryParse(prefs.getString(lastReportedDayKey) ?? '');
    var day = last == null || last.isBefore(earliest)
        ? earliest
        : _nextDay(AppDateUtils.dateOnly(last));

    var sent = 0;
    final id = installId;
    while (day.isBefore(today)) {
      final report = await buildUsageDayReport(db, day);
      final usage = usageOf?.call(day);
      if (report != null || usage != null) {
        await send({
          'install_id': id,
          'app_version': appVersion,
          'locale': locale,
          'signed_in': signedIn,
          'gender': ?gender,
          'day': _ymd(day),
          ...?report,
          'usage': ?usage,
        });
        sent++;
      }
      await prefs.setString(lastReportedDayKey, _ymd(day));
      await forgetUsage?.call(day);
      day = _nextDay(day);
    }
    return sent;
  }
}

DateTime _nextDay(DateTime day) => DateTime(day.year, day.month, day.day + 1);

String _ymd(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
