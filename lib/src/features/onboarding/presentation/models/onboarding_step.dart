import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';

enum OnboardingStep {
  welcome,
  language,
  gender,
  theme,
  location,
  notifications,
  finish;

  String label(AppLocalizations l10n) {
    return switch (this) {
      OnboardingStep.welcome => l10n.onboardingStepWelcome,
      OnboardingStep.language => l10n.onboardingStepLanguage,
      OnboardingStep.gender => l10n.onboardingStepGender,
      OnboardingStep.theme => l10n.onboardingStepTheme,
      OnboardingStep.location => l10n.onboardingStepLocation,
      OnboardingStep.notifications => l10n.onboardingStepNotifications,
      OnboardingStep.finish => l10n.onboardingStepFinish,
    };
  }

  IconData get icon {
    return switch (this) {
      OnboardingStep.welcome => Icons.auto_awesome_rounded,
      OnboardingStep.language => Icons.translate_rounded,
      OnboardingStep.theme => Icons.palette_outlined,
      OnboardingStep.gender => Icons.person_outline_rounded,
      OnboardingStep.location => Icons.location_on_outlined,
      OnboardingStep.notifications => Icons.notifications_active_outlined,
      OnboardingStep.finish => Icons.check_circle_outline_rounded,
    };
  }

  Color accent(AppThemeTokens tokens) {
    return switch (this) {
      OnboardingStep.welcome => tokens.primaryAccent,
      OnboardingStep.language => tokens.primaryAccent,
      OnboardingStep.gender => tokens.prayerAccent,
      OnboardingStep.theme => tokens.primaryAccent,
      OnboardingStep.location => tokens.prayerAccent,
      OnboardingStep.notifications => tokens.secondaryAccent,
      OnboardingStep.finish => tokens.successColor,
    };
  }
}
