import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/reading/sheets/log_reading/log_reading_sheet.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/reflection/sheets/log_reflection_sheet.dart';

void main() {
  setUpAll(() {
    WidgetController.hitTestWarningShouldBeFatal = true;
  });

  tearDownAll(() {
    WidgetController.hitTestWarningShouldBeFatal = false;
  });
  testWidgets('reading save failure preserves input and enables retry', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    await tester.pumpWidget(
      _testApp(
        database: database,
        child: LogReadingSheet(
          date: DateTime(2020),
          item: _readingItem(),
          log: null,
          category: null,
        ),
      ),
    );

    await tester.enterText(find.byType(EditableText).first, '7');

    final saveButton = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(LogReadingSheet), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).first)
          .controller
          .text,
      '7',
    );
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);
    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );

    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(LogReadingSheet), findsOneWidget);
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);
    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('reflection save failure preserves input and enables retry', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    await tester.pumpWidget(
      _testApp(
        database: database,
        child: LogReflectionSheet(
          date: DateTime(2020),
          item: _gratitudeItem(),
          log: null,
        ),
      ),
    );

    await tester.enterText(
      find.byType(EditableText).first,
      'Preserved gratitude',
    );

    final saveButton = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(LogReflectionSheet), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).first)
          .controller
          .text,
      'Preserved gratitude',
    );
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);
    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );

    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(LogReflectionSheet), findsOneWidget);
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);
    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );
  });
}

Widget _testApp({required AppDatabase database, required Widget child}) {
  return ProviderScope(
    overrides: [appDatabaseProvider.overrideWithValue(database)],
    child: MaterialApp(
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: child),
    ),
  );
}

TrackerItem _readingItem() {
  final now = DateTime.utc(2026, 8, 29);
  return TrackerItem(
    id: 'reading-item-1',
    remoteId: 'reading-item-remote-1',
    section: 'reading',
    categoryId: 'reading-category-1',
    title: 'Test Reading',
    trackerType: 'progress',
    targetValue: 10,
    unit: 'pages',
    iconKey: 'book',
    colorToken: 'reading',
    sortOrder: 0,
    isDefault: false,
    isFavorite: false,
    isArchived: false,
    reminderEnabled: false,
    syncStatus: 'local_only',
    createdAt: now,
    updatedAt: now,
    version: 1,
  );
}

TrackerItem _gratitudeItem() {
  final now = DateTime.utc(2026, 8, 29);
  return TrackerItem(
    id: 'reflection-item-1',
    remoteId: 'reflection-item-remote-1',
    section: 'gunah',
    categoryId: 'reflection-category-1',
    title: 'Test Gratitude',
    trackerType: 'reflection',
    metadataJson: '{"reflectionMode":"gratitude"}',
    iconKey: 'heart',
    colorToken: 'reflection',
    sortOrder: 0,
    isDefault: false,
    isFavorite: false,
    isArchived: false,
    reminderEnabled: false,
    syncStatus: 'local_only',
    createdAt: now,
    updatedAt: now,
    version: 1,
  );
}
