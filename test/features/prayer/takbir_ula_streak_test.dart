import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/takbir_ula_streak.dart';

/// Takbir-e-ula 40 days (gender plan J4, 2026-11-17).
void main() {
  var counter = 0;
  PrayerLog log(
    DateTime day,
    String prayer, {
    String fard = 'prayed',
    String jamaat = 'congregation',
    String punctuality = 'on_time',
    bool jumuah = false,
    String jumuahStatus = 'not_marked',
  }) {
    counter++;
    return PrayerLog(
      id: 'l$counter',
      remoteId: 'l$counter',
      prayerDate: day,
      prayerName: prayer,
      fardRakat: 4,
      fardStatus: fard,
      punctualityStatus: punctuality,
      jamaatStatus: jamaat,
      sunnahBeforeRakat: 0,
      sunnahBeforeStatus: 'not_applicable',
      sunnahAfterRakat: 0,
      sunnahAfterStatus: 'not_applicable',
      witrRakat: 0,
      witrStatus: 'not_applicable',
      isJumuah: jumuah,
      jumuahStatus: jumuahStatus,
      syncStatus: 'local_only',
      createdAt: day,
      updatedAt: day,
      version: 1,
      isArchived: false,
    );
  }

  const prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  List<PrayerLog> fullDay(DateTime day) => [
    for (final prayer in prayers) log(day, prayer),
  ];
  final today = DateTime(2026, 11, 18); // a Wednesday
  DateTime daysAgo(int n) => DateTime(today.year, today.month, today.day - n);

  test('full days in a row; today in progress does not break it', () {
    final logs = [
      for (var i = 1; i <= 3; i++) ...fullDay(daysAgo(i)),
      log(today, 'fajr'),
      log(today, 'dhuhr', jamaat: 'congregation_masbuq'),
    ];
    final progress = takbirUlaProgress(logs, today);
    expect(progress.streakDays, 3);
    expect(progress.todayCount, 1);
    expect(progress.reachedGoal, isFalse);
  });

  test('today counts once all five are done', () {
    final logs = [...fullDay(daysAgo(1)), ...fullDay(today)];
    expect(takbirUlaProgress(logs, today).streakDays, 2);
  });

  test('one prayer without it, or a day with no marks, starts again', () {
    final broken = [
      ...fullDay(daysAgo(1)),
      for (final prayer in prayers)
        log(
          daysAgo(2),
          prayer,
          jamaat: prayer == 'asr' ? 'alone' : 'congregation',
        ),
      ...fullDay(daysAgo(3)),
    ];
    expect(takbirUlaProgress(broken, today).streakDays, 1);

    // A gap (the app was not opened) also breaks it.
    final gap = [...fullDay(daysAgo(1)), ...fullDay(daysAgo(3))];
    expect(takbirUlaProgress(gap, today).streakDays, 1);
  });

  test("masbuq, late or kaza are not takbir-e-ula; Jumu'ah is", () {
    expect(
      isTakbirUlaLog(log(today, 'asr', jamaat: 'congregation_masbuq')),
      isFalse,
    );
    expect(
      isTakbirUlaLog(log(today, 'asr', punctuality: 'late_within_time')),
      isFalse,
    );
    expect(isTakbirUlaLog(log(today, 'asr', fard: 'kaza')), isFalse);
    expect(
      isTakbirUlaLog(
        log(today, 'dhuhr', jumuah: true, jumuahStatus: 'prayed_jumuah'),
      ),
      isTrue,
    );
  });

  test('forty days reach the goal', () {
    final logs = [for (var i = 1; i <= 40; i++) ...fullDay(daysAgo(i))];
    final progress = takbirUlaProgress(logs, today);
    expect(progress.streakDays, 40);
    expect(progress.reachedGoal, isTrue);
  });
}
