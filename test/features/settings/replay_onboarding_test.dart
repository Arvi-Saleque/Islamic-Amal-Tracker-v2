import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:islamic_amal_tracker_v2/src/app/app_router.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/locale_controller.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_providers.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/theme_controller.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/data/onboarding_preset_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/data/onboarding_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/presentation/models/onboarding_launch_mode.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/presentation/providers/onboarding_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/notifications/prayer_notification_scheduler.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

class FakeOnboardingPresetService extends OnboardingPresetService {
  FakeOnboardingPresetService(
    TrackerRepository trackerRepository,
    ReminderRepository reminderRepository,
  ) : super(trackerRepository: trackerRepository);

  int applyCount = 0;

  @override
  Future<void> applyPreset(dynamic preset, {dynamic l10n}) async {
    applyCount += 1;
  }
}

class FakePrayerNotificationScheduler extends PrayerNotificationScheduler {
  FakePrayerNotificationScheduler(
    AppDatabase database,
    ReminderNotificationService notificationService,
  ) : super(database: database, notificationService: notificationService);

  int scheduleCount = 0;

  Future<void> scheduleIfNeeded({
    required dynamic settings,
    required dynamic prayerRelativeRules,
    bool force = false,
  }) async {
    scheduleCount += 1;
  }
}

class FakeThemeController extends ThemeController {
  @override
  AppThemePreset build() => AppThemePreset.iamDark;

  @override
  void selectTheme(AppThemePreset preset) {
    state = preset;
  }
}

class FakeLocaleController extends LocaleController {
  @override
  Locale? build() => const Locale('bn');

  @override
  Future<void> setLocale(Locale locale) async {
    state = locale;
  }

  @override
  Future<void> useSystemLocale() async {
    state = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late SyncOutboxWriter outboxWriter;
  late SyncDeviceIdService deviceIdService;
  late SettingsRepository settingsRepository;
  late TrackerRepository trackerRepository;
  late ReminderRepository reminderRepository;
  late ReminderNotificationService reminderNotificationService;
  late SharedPreferences sharedPreferences;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async {
            if (call.method == 'getApplicationSupportDirectory') {
              return '.';
            }
            return null;
          },
        );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async => true,
        );

    SharedPreferences.setMockInitialValues({});
    sharedPreferences = await SharedPreferences.getInstance();

    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    outboxWriter = SyncOutboxWriter(outboxDao);
    deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    settingsRepository = SettingsRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    await deviceIdService.getOrCreateDeviceId();

    trackerRepository = TrackerRepository(
      database: database,
      idGenerator: IdGenerator(),
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );

    reminderRepository = ReminderRepository(
      database: database,
      idGenerator: IdGenerator(),
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
      trackerRepository: trackerRepository,
    );

    reminderNotificationService = ReminderNotificationService(
      database: database,
      plugin: FlutterLocalNotificationsPlugin(),
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<ProviderContainer> createContainer({
    required bool replayActive,
    OnboardingPresetService? presetService,
    PrayerNotificationScheduler? scheduler,
    bool failIfNotificationServiceIsRead = false,
  }) async {
    await sharedPreferences.setBool(
      onboardingReplayActiveSettingKey,
      replayActive,
    );

    return ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        appDatabaseProvider.overrideWithValue(database),
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
        syncDeviceIdServiceProvider.overrideWithValue(deviceIdService),
        syncOutboxWriterProvider.overrideWithValue(outboxWriter),
        themeControllerProvider.overrideWith(FakeThemeController.new),
        localeControllerProvider.overrideWith(FakeLocaleController.new),
        if (presetService != null)
          onboardingPresetServiceProvider.overrideWithValue(presetService),
        if (scheduler != null)
          prayerNotificationSchedulerProvider.overrideWithValue(scheduler),
        if (failIfNotificationServiceIsRead)
          reminderNotificationServiceProvider.overrideWith(
            (ref) => throw StateError(
              'Notification permission service must not be read in replay mode.',
            ),
          ),
      ],
    );
  }

  group('Onboarding replay persistence', () {
    test(
      'replay state is device-local and survives container recreation',
      () async {
        final first = await createContainer(replayActive: false);
        expect(first.read(onboardingReplayActiveProvider), isFalse);

        await first
            .read(onboardingReplayActiveProvider.notifier)
            .setActive(true);
        expect(first.read(onboardingReplayActiveProvider), isTrue);
        expect(
          sharedPreferences.getBool(onboardingReplayActiveSettingKey),
          isTrue,
        );
        first.dispose();

        final second = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          ],
        );
        expect(second.read(onboardingReplayActiveProvider), isTrue);
        second.dispose();
      },
    );

    test(
      'replay state does not modify onboarding.completed or app_settings',
      () async {
        final repository = OnboardingRepository(
          database: database,
          settingsRepository: settingsRepository,
        );
        await repository.setCompleted(true);

        final container = await createContainer(replayActive: false);
        await container
            .read(onboardingReplayActiveProvider.notifier)
            .setActive(true);

        expect(
          await settingsRepository.getSettingValue(
            onboardingCompletedSettingKey,
          ),
          'true',
        );
        expect(
          await settingsRepository.getSettingValue(
            onboardingReplayActiveSettingKey,
          ),
          isNull,
        );
        container.dispose();
      },
    );
  });

  test('router startup priority uses replay before first-run completion', () {
    expect(
      appRouterInitialLocation(
        const AppRouterParams(onboardingCompleted: false, replayActive: false),
      ),
      // A new install starts with onboarding, not a sign-in screen.
      onboardingPath,
    );
    expect(
      appRouterInitialLocation(
        const AppRouterParams(onboardingCompleted: true, replayActive: false),
      ),
      AppRoute.today.path,
    );
    expect(
      appRouterInitialLocation(
        const AppRouterParams(onboardingCompleted: false, replayActive: true),
      ),
      onboardingPath,
    );
    expect(
      appRouterInitialLocation(
        const AppRouterParams(onboardingCompleted: true, replayActive: true),
      ),
      onboardingPath,
    );
  });

  group('Onboarding controller isolation', () {
    test(
      'first-run completion keeps the existing production behavior',
      () async {
        final presetService = FakeOnboardingPresetService(
          trackerRepository,
          reminderRepository,
        );
        final scheduler = FakePrayerNotificationScheduler(
          database,
          reminderNotificationService,
        );
        final container = await createContainer(
          replayActive: false,
          presetService: presetService,
          scheduler: scheduler,
        );

        expect(
          container.read(onboardingControllerProvider).launchMode,
          OnboardingLaunchMode.firstRun,
        );

        await container.read(onboardingControllerProvider.notifier).complete();

        expect(
          await settingsRepository.getSettingValue(
            onboardingCompletedSettingKey,
          ),
          'true',
        );
        expect(presetService.applyCount, 1);
        container.dispose();
      },
    );

    test(
      'replay selections are local and completion has no setup side effects',
      () async {
        final repository = OnboardingRepository(
          database: database,
          settingsRepository: settingsRepository,
        );
        await repository.setCompleted(true);
        await settingsRepository.setSettingValue(
          appThemeSettingKey,
          'iam_dark',
        );
        await settingsRepository.setSettingValue(appLocaleSettingKey, 'bn');

        final presetService = FakeOnboardingPresetService(
          trackerRepository,
          reminderRepository,
        );
        final scheduler = FakePrayerNotificationScheduler(
          database,
          reminderNotificationService,
        );
        final container = await createContainer(
          replayActive: true,
          presetService: presetService,
          scheduler: scheduler,
          failIfNotificationServiceIsRead: true,
        );

        final controller = container.read(
          onboardingControllerProvider.notifier,
        );
        expect(
          container.read(onboardingControllerProvider).launchMode,
          OnboardingLaunchMode.replay,
        );

        controller.selectTheme(AppThemePreset.minimalWhite);
        controller.selectLanguage('en');
        await controller.enableNotifications();

        expect(container.read(themeControllerProvider), AppThemePreset.iamDark);
        expect(container.read(localeControllerProvider), const Locale('bn'));
        expect(
          await settingsRepository.getSettingValue(appThemeSettingKey),
          'iam_dark',
        );
        expect(
          await settingsRepository.getSettingValue(appLocaleSettingKey),
          'bn',
        );

        await controller.complete();

        expect(container.read(onboardingReplayActiveProvider), isFalse);
        expect(
          await settingsRepository.getSettingValue(
            onboardingCompletedSettingKey,
          ),
          'true',
        );
        expect(presetService.applyCount, 0);
        expect(scheduler.scheduleCount, 0);
        container.dispose();
      },
    );
  });
}
