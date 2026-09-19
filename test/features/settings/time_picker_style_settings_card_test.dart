import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/enums/time_picker_style.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/theme_controller.dart';
import 'package:islamic_amal_tracker_v2/src/core/time_picker/time_picker_style_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/widgets/time_picker_style_settings_card.dart';
import 'package:islamic_amal_tracker_v2/src/shared/widgets/time_picker/digital_time_picker.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

TimePickerStyleSettingsRepository _createRepository(AppDatabase database) {
  final outboxDao = SyncOutboxDao(database);
  final outboxWriter = SyncOutboxWriter(outboxDao);
  final deviceIdService = SyncDeviceIdService(
    SyncMetadataDao(database),
    localStore: MemorySyncDeviceIdLocalStore(),
  );
  final settingsRepository = SettingsRepository(
    database: database,
    outboxWriter: outboxWriter,
    deviceIdService: deviceIdService,
  );
  return TimePickerStyleSettingsRepository(
    settingsRepository: settingsRepository,
  );
}

Future<void> _disposeTestApp(WidgetTester tester, AppDatabase database) async {
  // Dispose Riverpod/widget listeners before closing the in-memory Drift DB.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
  await database.close();
}

void main() {
  testWidgets('shows localized time picker style options', (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());

    try {
      await tester.pumpWidget(_SettingsCardTestApp(database: database));

      expect(find.text('Time Selection Style'), findsOneWidget);
      expect(find.text('Analog Watch'), findsOneWidget);
      expect(find.text('Digital Clock'), findsOneWidget);
      expect(find.text('Preview'), findsNWidgets(2));
    } finally {
      await _disposeTestApp(tester, database);
    }
  });

  testWidgets('selecting digital saves preference and updates selected state', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());

    try {
      await tester.pumpWidget(_SettingsCardTestApp(database: database));
      await tester.tap(find.text('Select').last);
      await tester.pumpAndSettle();

      final repository = _createRepository(database);
      expect(await repository.getStyle(), TimePickerStyle.digital);
      expect(find.text('Selected'), findsOneWidget);
    } finally {
      await _disposeTestApp(tester, database);
    }
  });

  testWidgets('selecting analog saves preference from existing digital state', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());

    try {
      final repository = _createRepository(database);
      await repository.setStyle(TimePickerStyle.digital);

      await tester.pumpWidget(_SettingsCardTestApp(database: database));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select').first);
      await tester.pumpAndSettle();

      expect(await repository.getStyle(), TimePickerStyle.analog);
    } finally {
      await _disposeTestApp(tester, database);
    }
  });

  testWidgets('saved digital preference is selected after a fresh mount', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());

    try {
      await _createRepository(database).setStyle(TimePickerStyle.digital);

      await tester.pumpWidget(_SettingsCardTestApp(database: database));
      await tester.pumpAndSettle();

      final digitalCard = find.ancestor(
        of: find.text('Digital Clock'),
        matching: find.byType(AnimatedContainer),
      );

      expect(digitalCard, findsWidgets);
      expect(find.text('Selected'), findsOneWidget);
    } finally {
      await _disposeTestApp(tester, database);
    }
  });

  testWidgets('digital preview opens demo picker without saving preference', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());

    try {
      await tester.pumpWidget(_SettingsCardTestApp(database: database));
      await tester.tap(find.text('Preview').last);
      await tester.pumpAndSettle();

      expect(find.byType(DigitalTimePicker), findsOneWidget);

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      final repository = _createRepository(database);
      expect(await repository.getStyle(), TimePickerStyle.analog);
    } finally {
      await _disposeTestApp(tester, database);
    }
  });

  testWidgets('analog preview opens demo picker without saving preference', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());

    try {
      await _createRepository(database).setStyle(TimePickerStyle.digital);

      await tester.pumpWidget(_SettingsCardTestApp(database: database));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preview').first);
      await tester.pumpAndSettle();

      expect(find.byType(TimePickerDialog), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      final repository = _createRepository(database);
      expect(await repository.getStyle(), TimePickerStyle.digital);
    } finally {
      await _disposeTestApp(tester, database);
    }
  });
}

class _SettingsCardTestApp extends StatelessWidget {
  const _SettingsCardTestApp({required this.database});

  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    final outboxDao = SyncOutboxDao(database);
    final outboxWriter = SyncOutboxWriter(outboxDao);
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    final settingsRepository = SettingsRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );

    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
      ],
      child: MaterialApp(
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: TimePickerStyleSettingsCard(),
          ),
        ),
      ),
    );
  }
}
