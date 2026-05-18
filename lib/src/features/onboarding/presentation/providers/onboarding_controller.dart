import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/locale_controller.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../data/onboarding_repository.dart';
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

  @override
  OnboardingFormState build() {
    return OnboardingFormState(
      selectedTheme: ref.read(themeControllerProvider),
    );
  }

  void next() {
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
    if (localeCode == null) {
      ref.read(localeControllerProvider.notifier).useSystemLocale();
      state = state.copyWith(clearLocale: true);
      return;
    }

    ref.read(localeControllerProvider.notifier).setLocale(Locale(localeCode));
    state = state.copyWith(selectedLocaleCode: localeCode);
  }

  void selectTheme(AppThemePreset theme) {
    ref.read(themeControllerProvider.notifier).selectTheme(theme);
    state = state.copyWith(selectedTheme: theme);
  }

  void selectPrayerSetupMode(OnboardingPrayerSetupMode mode) {
    state = state.copyWith(prayerSetupMode: mode);
  }

  void selectMode(OnboardingMode mode) {
    state = state.copyWith(mode: mode);
  }

  void selectStarterPreset(OnboardingStarterPreset preset) {
    state = state.copyWith(starterPreset: preset);
  }

  void setNotificationsEnabled(bool enabled) {
    state = state.copyWith(notificationsEnabled: enabled);
  }

  Future<void> complete({OnboardingMode mode = OnboardingMode.guided}) async {
    state = state.copyWith(mode: mode, saving: true);
    try {
      await ref.read(onboardingRepositoryProvider).setCompleted(true);
    } finally {
      state = state.copyWith(saving: false);
    }
  }
}
