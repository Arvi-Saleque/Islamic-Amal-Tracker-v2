import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/analytics/usage_report.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Daily counts sent once a day, nothing personal (usage_report.dart).
void main() {
  late AppDatabase database;
  late TrackerRepository repository;
  late SharedPreferences prefs;
  final today = DateTime(2026, 11, 27);
  final yesterday = DateTime(2026, 11, 26);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(database: database);
    await database.seedInitialData();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  tearDown(() async {
    await database.close();
  });

  Future<String> item(TrackerSection section, String title) async {
    final category = (await repository.getCategories(section)).first;
    return repository.createTrackerItem(
      section: section,
      categoryId: category.id,
      title: title,
      trackerType: section == TrackerSection.dhikr
          ? TrackerType.counter
          : TrackerType.boolean,
      iconKey: 'star',
      colorToken: 'primary',
    );
  }

  UsageReporter reporter(List<Map<String, Object?>> sent) => UsageReporter(
    db: database,
    prefs: prefs,
    send: (report) async => sent.add(report),
    now: () => DateTime(2026, 11, 27, 21),
    appVersion: '2.3.3+1',
    locale: 'bn',
    signedIn: false,
  );

  test('a day with nothing marked has no report', () async {
    expect(await buildUsageDayReport(database, yesterday), isNull);
  });

  test('counts amal and dhikr of the day', () async {
    final amal = await item(TrackerSection.dailyAmal, 'make dua for parents');
    final dhikr = await item(TrackerSection.dhikr, 'Durood');
    await repository.setDailyAmalCompletion(
      trackerItemId: amal,
      date: yesterday,
      isCompleted: true,
    );
    await repository.addDhikrCount(
      trackerItemId: dhikr,
      date: yesterday,
      amount: 33,
      limitToSlot: false,
    );

    final report = (await buildUsageDayReport(database, yesterday))!;

    expect(report['day'], '2026-11-26');
    expect(report['amal'], {'make dua for parents': 1});
    expect(report['dhikr'], {'Durood': 33});
  });

  test('sends each past day once, never today, and resumes', () async {
    final amal = await item(TrackerSection.dailyAmal, 'use miswak');
    await repository.setDailyAmalCompletion(
      trackerItemId: amal,
      date: yesterday,
      isCompleted: true,
    );
    await repository.setDailyAmalCompletion(
      trackerItemId: amal,
      date: today,
      isCompleted: true,
    );

    final sent = <Map<String, Object?>>[];
    expect(await reporter(sent).reportPendingDays(), 1);
    expect(sent.single['day'], '2026-11-26');
    expect(
      sent.single['install_id'],
      prefs.getString(UsageReporter.installIdKey),
    );
    expect(sent.single['signed_in'], isFalse);

    // Same day again: nothing new.
    expect(await reporter(sent).reportPendingDays(), 0);
    expect(sent, hasLength(1));
  });

  test('a day with only time in the app is sent, with gender', () async {
    final usage = {'opens': 2, 'seconds': 300};
    final forgotten = <DateTime>[];
    final sent = <Map<String, Object?>>[];
    final withTime = UsageReporter(
      db: database,
      prefs: prefs,
      send: (report) async => sent.add(report),
      now: () => DateTime(2026, 11, 27, 21),
      appVersion: '2.3.4+1',
      locale: 'bn',
      signedIn: false,
      gender: 'female',
      usageOf: (day) => day == yesterday ? usage : null,
      forgetUsage: (day) async => forgotten.add(day),
    );

    expect(await withTime.reportPendingDays(), 1);
    expect(sent.single['day'], '2026-11-26');
    expect(sent.single['usage'], usage);
    expect(sent.single['gender'], 'female');
    expect(sent.single.containsKey('prayers'), isFalse);
    expect(forgotten, contains(yesterday));
  });

  test('no gender key when the question was not answered', () async {
    final amal = await item(TrackerSection.dailyAmal, 'use miswak');
    await repository.setDailyAmalCompletion(
      trackerItemId: amal,
      date: yesterday,
      isCompleted: true,
    );
    final sent = <Map<String, Object?>>[];
    await reporter(sent).reportPendingDays();
    expect(sent.single.containsKey('gender'), isFalse);
    expect(sent.single.containsKey('usage'), isFalse);
  });

  test('a failed send is tried again', () async {
    final amal = await item(TrackerSection.dailyAmal, 'use miswak');
    await repository.setDailyAmalCompletion(
      trackerItemId: amal,
      date: yesterday,
      isCompleted: true,
    );
    final failing = UsageReporter(
      db: database,
      prefs: prefs,
      send: (_) async => throw Exception('offline'),
      now: () => DateTime(2026, 11, 27, 21),
      appVersion: '2.3.3+1',
      locale: 'bn',
      signedIn: false,
    );
    await expectLater(failing.reportPendingDays(), throwsException);

    final sent = <Map<String, Object?>>[];
    expect(await reporter(sent).reportPendingDays(), 1);
  });
}
