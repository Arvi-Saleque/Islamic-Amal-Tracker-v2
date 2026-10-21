import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late TrackerRepository repository;
  late String itemId;
  final today = DateTime.now();

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(database: database);
    await database.seedInitialData();
    final category = (await repository.getCategories(
      TrackerSection.gunah,
    )).first;
    itemId = await repository.createTrackerItem(
      section: TrackerSection.gunah,
      categoryId: category.id,
      title: 'Backbiting',
      trackerType: TrackerType.reflection,
      iconKey: 'lock',
      colorToken: 'reflection',
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<List<GunahLog>> logs() => database.select(database.gunahLogs).get();

  test('a self-correction does not replace the daily reflection', () async {
    await repository.saveDailyReflection(
      trackerItemId: itemId,
      date: today,
      mood: 'calm',
      shortNote: 'A good day',
      tomorrowIntention: 'Fajr in jamaah',
    );
    await repository.addSelfCorrection(
      trackerItemId: itemId,
      date: today,
      mistakeText: 'Spoke harshly',
    );

    final rows = await logs();
    expect(rows, hasLength(2));
    final daily = rows.singleWhere(
      (row) => row.reflectionType == 'daily_reflection',
    );
    final correction = rows.singleWhere(
      (row) => row.reflectionType == 'self_correction',
    );
    expect(daily.mood, 'calm');
    expect(daily.shortNote, 'A good day');
    expect(daily.mistakeText, isNull);
    expect(correction.mistakeText, 'Spoke harshly');
  });

  test('saving the daily reflection keeps the self-correction', () async {
    await repository.addSelfCorrection(
      trackerItemId: itemId,
      date: today,
      mistakeText: 'Spoke harshly',
    );
    await repository.saveDailyReflection(
      trackerItemId: itemId,
      date: today,
      mood: 'calm',
      shortNote: 'A good day',
      tomorrowIntention: '',
    );

    final rows = await logs();
    expect(rows, hasLength(2));
    expect(
      rows
          .singleWhere((row) => row.reflectionType == 'self_correction')
          .mistakeText,
      'Spoke harshly',
    );
  });

  test('two self-corrections on one day are both kept', () async {
    await repository.addSelfCorrection(
      trackerItemId: itemId,
      date: today,
      mistakeText: 'First',
    );
    await repository.addSelfCorrection(
      trackerItemId: itemId,
      date: today,
      mistakeText: 'Second',
    );

    final texts = (await logs()).map((row) => row.mistakeText).toList();
    expect(texts, unorderedEquals(['First', 'Second']));
  });

  test(
    'logging a status from the item sheet keeps the day\'s muhasabah',
    () async {
      await repository.saveDailyReflection(
        trackerItemId: itemId,
        date: today,
        mood: 'calm',
        shortNote: 'A good day',
        tomorrowIntention: 'Fajr in jamaah',
      );
      // The log sheet only sends status, resistance and note.
      await repository.setGunahReflection(
        trackerItemId: itemId,
        date: today,
        status: GunahStatus.resisted,
        resistanceCount: 2,
        note: 'held back',
      );

      final daily = (await logs()).single;
      expect(daily.status, GunahStatus.resisted.value);
      expect(daily.resistanceCount, 2);
      expect(daily.mood, 'calm');
      expect(daily.shortNote, 'A good day');
      expect(daily.tomorrowIntention, 'Fajr in jamaah');

      // An empty text still clears the field.
      await repository.saveDailyReflection(
        trackerItemId: itemId,
        date: today,
        mood: 'calm',
        shortNote: 'Changed',
        tomorrowIntention: '',
      );
      expect((await logs()).single.tomorrowIntention, isNull);
    },
  );
}
