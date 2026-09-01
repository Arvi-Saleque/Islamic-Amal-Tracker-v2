import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/smart_reminder_engine.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late ProviderContainer container;
  late TrackerRepository repository;
  late SmartReminderEngine engine;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
    );
    repository = buildTestTrackerRepository(database: database);
    engine = container.read(smartReminderEngineProvider);
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  testWidgets('late completion suggestion ignores tombstoned daily amal logs', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (value) {
            context = value;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    for (final suggestionId in const [
      'missed_fajr_sleep_reminder',
      'reminders_bundling_suggestion',
      'low_progress_streak_protection',
      'friday_routine_suggestion',
      'ramadan_suhur_suggestion',
    ]) {
      await engine.setSuggestionState(suggestionId, 'dismissed');
    }

    final categoryId = await repository.createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Daily Amal',
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    final itemId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: 'Late completion target',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    await database
        .into(database.reminderRules)
        .insert(
          ReminderRulesCompanion.insert(
            id: 'late-rule',
            targetType: ReminderTargetType.trackerItem.value,
            targetId: itemId,
            title: 'Late rule',
            scheduleType: Value(ReminderScheduleType.fixedTime.value),
            hour: const Value(6),
            minute: const Value(0),
          ),
        );

    final today = DateTime.now();
    final deletedAt = today.toUtc();
    for (var dayOffset = 1; dayOffset <= 3; dayOffset++) {
      final logDate = DateTime(
        today.year,
        today.month,
        today.day,
      ).subtract(Duration(days: dayOffset));
      await database
          .into(database.dailyAmalLogs)
          .insert(
            DailyAmalLogsCompanion.insert(
              id: 'deleted-log-$dayOffset',
              trackerItemId: itemId,
              logDate: logDate,
              isCompleted: const Value(true),
              completedAt: Value(
                DateTime.utc(logDate.year, logDate.month, logDate.day, 8),
              ),
              deletedAt: Value(deletedAt),
            ),
          );
    }

    expect(context.mounted, isTrue);
    final suggestions = await engine.evaluateSuggestions(context);

    expect(
      suggestions.map((suggestion) => suggestion.id),
      isNot(contains('late_completion_late-rule')),
    );
    expect(await database.select(database.dailyAmalLogs).get(), hasLength(3));
  });
}
