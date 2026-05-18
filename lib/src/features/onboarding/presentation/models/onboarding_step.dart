import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';

enum OnboardingStep {
  welcome,
  language,
  theme,
  location,
  prayerRules,
  setupMode,
  notifications,
  finish;

  String label(AppLocalizations l10n) {
    return switch (this) {
      OnboardingStep.welcome => l10n.onboardingStepWelcome,
      OnboardingStep.language => l10n.onboardingStepLanguage,
      OnboardingStep.theme => l10n.onboardingStepTheme,
      OnboardingStep.location => l10n.onboardingStepLocation,
      OnboardingStep.prayerRules => l10n.onboardingStepPrayerRules,
      OnboardingStep.setupMode => l10n.onboardingStepSetupMode,
      OnboardingStep.notifications => l10n.onboardingStepNotifications,
      OnboardingStep.finish => l10n.onboardingStepFinish,
    };
  }

  IconData get icon {
    return switch (this) {
      OnboardingStep.welcome => Icons.auto_awesome_rounded,
      OnboardingStep.language => Icons.translate_rounded,
      OnboardingStep.theme => Icons.palette_outlined,
      OnboardingStep.location => Icons.location_on_outlined,
      OnboardingStep.prayerRules => Icons.mosque_outlined,
      OnboardingStep.setupMode => Icons.tune_rounded,
      OnboardingStep.notifications => Icons.notifications_active_outlined,
      OnboardingStep.finish => Icons.check_circle_outline_rounded,
    };
  }

  Color accent(AppThemeTokens tokens) {
    return switch (this) {
      OnboardingStep.welcome => tokens.primaryAccent,
      OnboardingStep.language => tokens.infoColor,
      OnboardingStep.theme => tokens.settingsAccent,
      OnboardingStep.location => tokens.prayerAccent,
      OnboardingStep.prayerRules => tokens.prayerAccent,
      OnboardingStep.setupMode => tokens.amalAccent,
      OnboardingStep.notifications => tokens.warningColor,
      OnboardingStep.finish => tokens.successColor,
    };
  }
}
