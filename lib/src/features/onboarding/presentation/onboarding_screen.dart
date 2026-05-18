import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../prayer/presentation/prayer_time_settings_panel.dart';
import 'models/onboarding_mode.dart';
import 'models/onboarding_step.dart';
import 'providers/onboarding_controller.dart';
import 'steps/finish_step.dart';
import 'steps/language_step.dart';
import 'steps/location_step.dart';
import 'steps/notification_step.dart';
import 'steps/prayer_rules_step.dart';
import 'steps/setup_mode_step.dart';
import 'steps/theme_step.dart';
import 'steps/welcome_step.dart';
import 'widgets/onboarding_page_scaffold.dart';
import 'widgets/onboarding_primary_button.dart';
import 'widgets/onboarding_progress_header.dart';
import 'widgets/onboarding_secondary_button.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final selectedLocale = ref.watch(localeControllerProvider);
    final selectedTheme = ref.watch(themeControllerProvider);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final accent = state.currentStep.accent(tokens);

    return OnboardingPageScaffold(
      header: OnboardingProgressHeader(
        currentStep: state.currentStep,
        steps: OnboardingController.steps,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: KeyedSubtree(
          key: ValueKey(state.currentStep),
          child: _stepBody(
            context,
            state.currentStep,
            ref,
            selectedLocale?.languageCode ?? state.selectedLocaleCode,
            selectedTheme,
          ),
        ),
      ),
      actions: Column(
        children: [
          OnboardingPrimaryButton(
            label: state.currentStep == OnboardingStep.welcome
                ? l10n.onboardingGetStarted
                : state.currentStep == OnboardingStep.finish
                ? l10n.onboardingStartTracking
                : l10n.onboardingNext,
            icon: state.currentStep == OnboardingStep.finish
                ? Icons.check_rounded
                : Icons.arrow_forward_rounded,
            accent: accent,
            onPressed: state.saving
                ? null
                : state.currentStep == OnboardingStep.finish
                ? () => controller.complete()
                : controller.next,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (state.currentStep == OnboardingStep.welcome)
            OnboardingSecondaryButton(
              label: l10n.onboardingContinueManually,
              onPressed: () => controller.complete(mode: OnboardingMode.manual),
            )
          else
            OnboardingSecondaryButton(
              label: l10n.onboardingBack,
              onPressed: controller.previous,
            ),
        ],
      ),
    );
  }

  Widget _stepBody(
    BuildContext context,
    OnboardingStep step,
    WidgetRef ref,
    String? selectedLocaleCode,
    AppThemePreset selectedTheme,
  ) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);

    return switch (step) {
      OnboardingStep.welcome => const WelcomeStep(),
      OnboardingStep.language => LanguageStep(
        selectedLocaleCode: selectedLocaleCode,
        onSelected: controller.selectLanguage,
      ),
      OnboardingStep.theme => ThemeStep(
        selectedTheme: selectedTheme,
        onSelected: controller.selectTheme,
      ),
      OnboardingStep.location => LocationStep(
        selectedMode: state.prayerSetupMode,
        onSelected: controller.selectPrayerSetupMode,
        onOpenPrayerSettings: () => _showPrayerSettings(context),
      ),
      OnboardingStep.prayerRules => PrayerRulesStep(
        onOpenPrayerSettings: () => _showPrayerSettings(context),
      ),
      OnboardingStep.setupMode => SetupModeStep(
        selectedMode: state.mode,
        selectedPreset: state.starterPreset,
        onModeSelected: controller.selectMode,
        onPresetSelected: controller.selectStarterPreset,
      ),
      OnboardingStep.notifications => NotificationStep(
        notificationsEnabled: state.notificationsEnabled,
        onChanged: controller.setNotificationsEnabled,
      ),
      OnboardingStep.finish => const FinishStep(),
    };
  }

  void _showPrayerSettings(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.cardBackground.withValues(alpha: 0),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.86,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, controller) {
            return PremiumBottomSheet(
              controller: controller,
              title: l10n.prayerTimeSettingsTitle,
              subtitle: l10n.onboardingLocationSheetSubtitle,
              children: const [PrayerTimeSettingsPanel()],
            );
          },
        );
      },
    );
  }
}
