import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../../../core/localization/background_l10n_loader.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../data/onboarding_preset_service.dart';
import '../../data/onboarding_repository.dart';
import '../../../reminders/data/reminder_notification_service.dart';
import '../../../reminders/data/reminder_repository.dart';
import '../../../prayer/data/prayer_notification_scheduler.dart';
import '../../../prayer/data/prayer_gender_service.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/domain/prayer_gender.dart';
import '../models/onboarding_launch_mode.dart';
import '../models/onboarding_mode.dart';
import '../models/onboarding_prayer_setup_mode.dart';
import '../models/onboarding_starter_preset.dart';
import '../models/onboarding_step.dart';
import 'onboarding_form_state.dart';

final onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingFormState>(
      OnboardingController.new,
    );

class OnboardingController extends Notifier<OnboardingFormState> {
  static const steps = OnboardingStep.values;
  PrayerNotificationRescheduleOutcome _notificationRescheduleOutcome =
      const PrayerNotificationRescheduleOutcome.complete();

  PrayerNotificationRescheduleOutcome get notificationRescheduleOutcome =>
      _notificationRescheduleOutcome;

  @override
  OnboardingFormState build() {
    final isReplay = ref.read(onboardingReplayActiveProvider);
    return OnboardingFormState(
      selectedLocaleCode: ref.read(localeControllerProvider)?.languageCode,
      selectedTheme: ref.read(themeControllerProvider),
      launchMode: isReplay
          ? OnboardingLaunchMode.replay
          : OnboardingLaunchMode.firstRun,
      // Known already (a replay, or signed in on the first step).
      gender: ref.read(prayerGenderProvider).value,
    );
  }

  /// "ভাই" / "বোন": saved right away, like the language.
  void selectGender(PrayerGender gender) {
    state = state.copyWith(gender: gender);
    unawaited(
      ref.read(prayerGenderServiceProvider).save(gender).catchError((_) {}),
    );
  }

  /// The gender step needs an answer before "পরবর্তী".
  bool get canGoNext =>
      state.currentStep != OnboardingStep.gender || state.gender != null;

  void next() {
    if (!canGoNext) return;
    final index = steps.indexOf(state.currentStep);
    if (index >= steps.length - 1) return;
    state = state.copyWith(currentStep: steps[index + 1]);
  }

  void previous() {
    final index = steps.indexOf(state.currentStep);
    if (index <= 0) return;
    state = state.copyWith(currentStep: steps[index - 1]);
  }

  void selectLanguage(String? localeCode) {
    if (state.launchMode == OnboardingLaunchMode.replay) {
      state = localeCode == null
          ? state.copyWith(clearLocale: true)
          : state.copyWith(selectedLocaleCode: localeCode);
      return;
    }

    if (localeCode == null) {
      ref.read(localeControllerProvider.notifier).useSystemLocale();
      state = state.copyWith(clearLocale: true);
      return;
    }

    ref.read(localeControllerProvider.notifier).setLocale(Locale(localeCode));
    state = state.copyWith(selectedLocaleCode: localeCode);
  }

  void selectTheme(AppThemePreset theme) {
    if (state.launchMode == OnboardingLaunchMode.firstRun) {
      ref.read(themeControllerProvider.notifier).selectTheme(theme);
    }
    state = state.copyWith(selectedTheme: theme);
  }

  void selectPrayerSetupMode(OnboardingPrayerSetupMode mode) {
    state = state.copyWith(prayerSetupMode: mode);
  }

  void selectMode(OnboardingMode mode) {
    state = state.copyWith(mode: mode);
  }

  void selectStarterPreset(OnboardingStarterPreset preset) {
    state = state.copyWith(mode: OnboardingMode.guided, starterPreset: preset);
  }

  Future<void> enableNotifications() async {
    if (state.launchMode == OnboardingLaunchMode.replay) {
      state = state.copyWith(
        notificationsEnabled: true,
        notificationPermissionRequested: false,
        notificationPermissionGranted: false,
      );
      _notificationRescheduleOutcome =
          const PrayerNotificationRescheduleOutcome.complete();
      return;
    }

    final granted = await ref
        .read(reminderNotificationServiceProvider)
        .requestNotificationPermission();

    state = state.copyWith(
      notificationsEnabled: granted,
      notificationPermissionRequested: true,
      notificationPermissionGranted: granted,
    );

    if (!granted) {
      _notificationRescheduleOutcome =
          const PrayerNotificationRescheduleOutcome.complete();
      return;
    }

    final settings = await ref
        .read(prayerSettingsRepositoryProvider)
        .getPrayerTimeSettings();
    if (!settings.hasLocation) {
      _notificationRescheduleOutcome =
          const PrayerNotificationRescheduleOutcome.complete();
      return;
    }

    _notificationRescheduleOutcome = await runPrayerWindowReschedule(() async {
      final rules = await ref
          .read(reminderRepositoryProvider)
          .getPrayerRelativeRules();
      return ref
          .read(prayerNotificationSchedulerProvider)
          .scheduleIfNeeded(
            settings: settings,
            prayerRelativeRules: rules,
            force: true,
          );
    });
  }

  void skipNotifications() {
    state = state.copyWith(
      notificationsEnabled: false,
      notificationPermissionRequested: false,
      notificationPermissionGranted: false,
    );
  }

  Future<void> _scheduleFixedTimeReminders() async {
    try {
      final rules = await ref
          .read(reminderRepositoryProvider)
          .watchEnabledRules()
          .first;
      await ref
          .read(reminderNotificationServiceProvider)
          .rescheduleAllActiveReminders(rules);
    } catch (error, stackTrace) {
      debugPrint('Scheduling onboarding reminders failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> complete({OnboardingMode? mode}) async {
    final effectiveMode = mode ?? state.mode;
    final setupMode = effectiveMode == OnboardingMode.manual
        ? 'manual'
        : state.starterPreset.settingValue;

    state = state.copyWith(mode: effectiveMode, saving: true);
    _notificationRescheduleOutcome =
        const PrayerNotificationRescheduleOutcome.complete();
    try {
      if (state.launchMode == OnboardingLaunchMode.replay) {
        await ref
            .read(onboardingReplayActiveProvider.notifier)
            .setActive(false);
      } else {
        final repository = ref.read(onboardingRepositoryProvider);

        // Normal First-Run Completion Mode:
        if (effectiveMode == OnboardingMode.guided) {
          // Item names in the language chosen during onboarding (or the
          // device language when "system" was picked).
          final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
          await ref
              .read(onboardingPresetServiceProvider)
              .applyPreset(state.starterPreset, l10n: l10n);
        }

        await repository.setSetupMode(setupMode);
        await repository.setCompleted(true);

        // The preset only writes fixed-time reminder rules to the database.
        // Schedule them now, otherwise they stay silent until the next cold
        // start.
        if (effectiveMode == OnboardingMode.guided) {
          await _scheduleFixedTimeReminders();
        }

        // Reschedule notifications if location and notifications are enabled
        final settings = await ref
            .read(prayerSettingsRepositoryProvider)
            .getPrayerTimeSettings();
        if (settings.hasLocation && state.notificationsEnabled) {
          _notificationRescheduleOutcome = await runPrayerWindowReschedule(
            () async {
              final rules = await ref
                  .read(reminderRepositoryProvider)
                  .getPrayerRelativeRules();
              return ref
                  .read(prayerNotificationSchedulerProvider)
                  .scheduleIfNeeded(
                    settings: settings,
                    prayerRelativeRules: rules,
                    force: true,
                  );
            },
          );
        }
      }
    } finally {
      state = state.copyWith(saving: false);
    }
  }
}
