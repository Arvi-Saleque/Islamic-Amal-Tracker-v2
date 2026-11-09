import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/amal_widget_snapshot.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/amal_widget_snapshot_service.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late TrackerRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(
      database: database,
      idGenerator: IdGenerator(),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('legacy Daily Amal snapshot without a date is stale by default', () {
    final snapshot = AmalWidgetSnapshot.fromJson(const <String, dynamic>{});
    expect(snapshot.snapshotDateIso, isEmpty);
  });

  test(
    'builds pending-only Daily Amal snapshot with remaining count',
    () async {
      final categoryId = await repository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Custom',
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      final pendingId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Give sadaqah',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      final completedId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Read Surah Mulk',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      final date = DateTime(2026, 5, 30);
      await repository.setDailyAmalCompletion(
        trackerItemId: completedId,
        date: date,
        isCompleted: true,
      );

      final snapshot = buildAmalWidgetSnapshot(
        snapshotDateIso: '2026-05-30',
        l10n: AppLocalizationsEn(),
        localeCode: 'en',
        tokens: AppTheme.tokensForPreset(AppThemePreset.iamLight),
        items: await repository.getItems(TrackerSection.dailyAmal),
        logs: await repository.watchDailyAmalLogsForDate(date).first,
        categories: await repository.getCategories(TrackerSection.dailyAmal),
      );

      expect(snapshot.title, 'AMAL');
      expect(snapshot.snapshotDateIso, '2026-05-30');
      expect(
        AmalWidgetSnapshot.fromJson(snapshot.toJson()).snapshotDateIso,
        '2026-05-30',
      );
      expect(snapshot.remainingLabel, '1 left');
      expect(snapshot.pendingItems.map((item) => item.trackerItemId), [
        pendingId,
      ]);
      expect(snapshot.pendingItems.single.title, 'Give sadaqah');
      expect(snapshot.doneCount, 1);
      expect(snapshot.totalCount, 2);
      expect(snapshot.progressLabel, '1/2');
      final roundTrip = AmalWidgetSnapshot.fromJson(snapshot.toJson());
      expect(roundTrip.progressLabel, '1/2');

      final bangla = buildAmalWidgetSnapshot(
        snapshotDateIso: '2026-05-30',
        l10n: AppLocalizationsEn(),
        localeCode: 'bn',
        tokens: AppTheme.tokensForPreset(AppThemePreset.iamLight),
        items: await repository.getItems(TrackerSection.dailyAmal),
        logs: await repository.watchDailyAmalLogsForDate(date).first,
        categories: await repository.getCategories(TrackerSection.dailyAmal),
      );
      expect(bangla.remainingLabel, '১ বাকি');
      expect(bangla.progressLabel, '১/২');
    },
  );

  test('builds all-completed empty state snapshot', () async {
    final categoryId = await repository.createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Custom',
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: 'Parents dua',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    final date = DateTime(2026, 5, 30);
    await repository.setDailyAmalCompletion(
      trackerItemId: itemId,
      date: date,
      isCompleted: true,
    );

    final snapshot = buildAmalWidgetSnapshot(
      snapshotDateIso: '2026-05-30',
      l10n: AppLocalizationsEn(),
      localeCode: 'en',
      tokens: AppTheme.tokensForPreset(AppThemePreset.iamLight),
      items: await repository.getItems(TrackerSection.dailyAmal),
      logs: await repository.watchDailyAmalLogsForDate(date).first,
      categories: await repository.getCategories(TrackerSection.dailyAmal),
    );

    expect(snapshot.pendingItems, isEmpty);
    expect(snapshot.remainingLabel, 'Done');
    expect(snapshot.emptyTitle, 'All completed ✓');
    expect(snapshot.emptySubtitle, 'Open Daily Amal');
  });
}
