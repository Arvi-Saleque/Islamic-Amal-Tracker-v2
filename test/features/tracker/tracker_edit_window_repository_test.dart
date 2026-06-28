import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late TrackerRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(
      database: database,
      nowProvider: () => DateTime(2026, 6, 27, 18),
      enforceHistoricalEditWindow: true,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'rejects tracker writes outside today and the previous 6 days',
    () async {
      final tooOld = DateTime(2026, 6, 20);
      final future = DateTime(2026, 6, 28);

      await expectLater(
        repository.setDailyAmalProgress(
          trackerItemId: 'item',
          date: tooOld,
          completedValue: 1,
        ),
        throwsArgumentError,
      );

      await expectLater(
        repository.addDhikrCount(
          trackerItemId: 'item',
          date: future,
          amount: 1,
        ),
        throwsArgumentError,
      );

      await expectLater(
        repository.setDhikrCount(
          trackerItemId: 'item',
          date: tooOld,
          completedCount: 1,
        ),
        throwsArgumentError,
      );

      await expectLater(
        repository.setReadingProgress(
          trackerItemId: 'item',
          date: future,
          readingType: ReadingType.quran,
          completedValue: 1,
          unit: ReadingUnit.pages,
        ),
        throwsArgumentError,
      );

      await expectLater(
        repository.setGunahReflection(
          trackerItemId: 'item',
          date: tooOld,
          status: GunahStatus.cleanDay,
        ),
        throwsArgumentError,
      );

      await expectLater(
        repository.deleteGunahReflection(trackerItemId: 'item', date: future),
        throwsArgumentError,
      );
    },
  );

  test('self-correction status respects the 7-day edit window', () async {
    final unrestrictedRepository = buildTestTrackerRepository(
      database: database,
      nowProvider: () => DateTime(2026, 6, 27, 18),
      enforceHistoricalEditWindow: false,
    );

    final categoryId = await unrestrictedRepository.createCategory(
      section: TrackerSection.gunah,
      name: 'Reflection',
      iconKey: 'reflection',
      colorToken: 'reflection',
    );

    final itemId = await unrestrictedRepository.createTrackerItem(
      section: TrackerSection.gunah,
      categoryId: categoryId,
      title: 'Self Correction',
      trackerType: TrackerType.reflection,
      iconKey: 'reflection',
      colorToken: 'reflection',
    );

    await unrestrictedRepository.addSelfCorrection(
      trackerItemId: itemId,
      mistakeText: 'Too old correction',
      correctionStatus: 'planned',
      date: DateTime(2026, 6, 20),
    );

    await unrestrictedRepository.addSelfCorrection(
      trackerItemId: itemId,
      mistakeText: 'Boundary correction',
      correctionStatus: 'planned',
      date: DateTime(2026, 6, 21),
    );

    final insertedLogs = await database.select(database.gunahLogs).get();

    final tooOldLog = insertedLogs.singleWhere(
      (log) => log.logDate == DateTime(2026, 6, 20),
    );
    final boundaryLog = insertedLogs.singleWhere(
      (log) => log.logDate == DateTime(2026, 6, 21),
    );

    final outboxCountBefore =
        (await database.select(database.syncOutbox).get()).length;

    await expectLater(
      repository.markSelfCorrectionDone(tooOldLog.id),
      throwsArgumentError,
    );

    final tooOldAfterRejection =
        (await database.select(database.gunahLogs).get()).singleWhere(
          (log) => log.id == tooOldLog.id,
        );

    final outboxCountAfterRejection =
        (await database.select(database.syncOutbox).get()).length;

    expect(tooOldAfterRejection.correctionStatus, 'planned');
    expect(tooOldAfterRejection.correctionCompletedAt, isNull);
    expect(tooOldAfterRejection.version, tooOldLog.version);
    expect(outboxCountAfterRejection, outboxCountBefore);

    await repository.markSelfCorrectionDone(boundaryLog.id);

    final boundaryAfterUpdate =
        (await database.select(database.gunahLogs).get()).singleWhere(
          (log) => log.id == boundaryLog.id,
        );

    expect(boundaryAfterUpdate.correctionStatus, 'done');
    expect(boundaryAfterUpdate.correctionCompletedAt, isNotNull);
    expect(boundaryAfterUpdate.version, boundaryLog.version + 1);
  });
}
