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
import 'package:islamic_amal_tracker_v2/src/shared/widgets/time_picker/app_time_picker.dart';
import 'package:islamic_amal_tracker_v2/src/shared/widgets/time_picker/digital_time_picker.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

SettingsRepository _createSettingsRepository(AppDatabase database) {
  final outboxDao = SyncOutboxDao(database);
  final outboxWriter = SyncOutboxWriter(outboxDao);
  final deviceIdService = SyncDeviceIdService(
    SyncMetadataDao(database),
    localStore: MemorySyncDeviceIdLocalStore(),
  );
  return SettingsRepository(
    database: database,
    outboxWriter: outboxWriter,
    deviceIdService: deviceIdService,
  );
}

void main() {
  testWidgets('opens analog picker when analog override is provided', (
    tester,
  ) async {
    await tester.pumpWidget(
      _TimePickerTestApp(
        onPressed: (context) {
          return AppTimePicker.show(
            context: context,
            initialTime: const TimeOfDay(hour: 9, minute: 15),
            overrideStyle: TimePickerStyle.analog,
          );
        },
      ),
    );

    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    expect(find.byType(TimePickerDialog), findsOneWidget);
  });

  testWidgets('opens digital picker when digital override is provided', (
    tester,
  ) async {
    await tester.pumpWidget(
      _TimePickerTestApp(
        onPressed: (context) {
          return AppTimePicker.show(
            context: context,
            initialTime: const TimeOfDay(hour: 21, minute: 45),
            overrideStyle: TimePickerStyle.digital,
          );
        },
      ),
    );

    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    expect(find.byType(DigitalTimePicker), findsOneWidget);
  });

  testWidgets('reads controller state when no override is provided', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final settingsRepo = _createSettingsRepository(database);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          settingsRepositoryProvider.overrideWithValue(settingsRepo),
        ],
        child: const _ControllerTimePickerTestApp(),
      ),
    );

    await tester.tap(find.text('Use digital'));
    await tester.pump();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(DigitalTimePicker), findsOneWidget);
  });

  testWidgets('opens saved digital style on the first attempt while loading', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final settingsRepo = _createSettingsRepository(database);

    await TimePickerStyleSettingsRepository(
      settingsRepository: settingsRepo,
    ).setStyle(TimePickerStyle.digital);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          settingsRepositoryProvider.overrideWithValue(settingsRepo),
        ],
        child: const _ControllerTimePickerTestApp(),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(DigitalTimePicker), findsOneWidget);
  });

  testWidgets('opens saved analog style on the first attempt while loading', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final settingsRepo = _createSettingsRepository(database);

    await TimePickerStyleSettingsRepository(
      settingsRepository: settingsRepo,
    ).setStyle(TimePickerStyle.analog);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          settingsRepositoryProvider.overrideWithValue(settingsRepo),
        ],
        child: const _ControllerTimePickerTestApp(),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(TimePickerDialog), findsOneWidget);
  });

  testWidgets('falls back to analog when no preference is saved', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final settingsRepo = _createSettingsRepository(database);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          settingsRepositoryProvider.overrideWithValue(settingsRepo),
        ],
        child: _TimePickerTestApp(
          onPressed: (context) {
            return AppTimePicker.show(
              context: context,
              initialTime: const TimeOfDay(hour: 7, minute: 0),
            );
          },
        ),
      ),
    );

    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    expect(find.byType(TimePickerDialog), findsOneWidget);
  });
}

class _ControllerTimePickerTestApp extends ConsumerWidget {
  const _ControllerTimePickerTestApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = ref.watch(timePickerStyleControllerProvider);

    return MaterialApp(
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(style.value?.storageKey ?? 'loading'),
                  ElevatedButton(
                    onPressed: () => ref
                        .read(timePickerStyleControllerProvider.notifier)
                        .selectStyle(TimePickerStyle.digital),
                    child: const Text('Use digital'),
                  ),
                  ElevatedButton(
                    onPressed: () => AppTimePicker.show(
                      context: context,
                      initialTime: const TimeOfDay(hour: 7, minute: 0),
                    ),
                    child: const Text('Open'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TimePickerTestApp extends StatelessWidget {
  const _TimePickerTestApp({required this.onPressed});

  final Future<TimeOfDay?> Function(BuildContext context) onPressed;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => onPressed(context),
                child: const Text('Open'),
              ),
            ),
          );
        },
      ),
    );
  }
}
