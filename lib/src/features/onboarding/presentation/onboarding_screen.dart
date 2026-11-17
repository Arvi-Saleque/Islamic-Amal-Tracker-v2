import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/app_theme_preset.dart';
import 'models/onboarding_step.dart';
import 'providers/onboarding_controller.dart';
import 'steps/finish_step.dart';
import 'steps/gender_step.dart';
import 'steps/language_step.dart';
import 'steps/location_step.dart';
import 'steps/notification_step.dart';
import 'steps/theme_step.dart';
import 'steps/welcome_step.dart';
import 'widgets/onboarding_page_scaffold.dart';
import 'widgets/onboarding_primary_button.dart';
import 'widgets/onboarding_progress_header.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'models/onboarding_launch_mode.dart';
import '../data/onboarding_repository.dart';
import 'widgets/onboarding_secondary_button.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final accent = state.currentStep.accent(tokens);
    final isReplay = state.launchMode == OnboardingLaunchMode.replay;

    return PopScope(
      canPop: !isReplay,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _showExitConfirmation(context, ref);
      },
      child: OnboardingPageScaffold(
        header: OnboardingProgressHeader(
          currentStep: state.currentStep,
          steps: OnboardingController.steps,
          onClose: isReplay ? () => _showExitConfirmation(context, ref) : null,
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(
            key: ValueKey(state.currentStep),
            child: _stepBody(
              context,
              state.currentStep,
              ref,
              state.selectedLocaleCode,
              state.selectedTheme,
            ),
          ),
        ),
        actions: Column(
          children: [
            OnboardingPrimaryButton(
              label: state.currentStep == OnboardingStep.welcome
                  ? l10n.onboardingGetStarted
                  : state.currentStep == OnboardingStep.finish
                  ? l10n.onboardingStartUsingApp
                  : l10n.onboardingNext,
              icon: state.currentStep == OnboardingStep.finish
                  ? Icons.check_rounded
                  : Icons.arrow_forward_rounded,
              accent: accent,
              onPressed: state.saving || !controller.canGoNext
                  ? null
                  : state.currentStep == OnboardingStep.finish
                  ? () async {
                      await controller.complete();
                    }
                  : controller.next,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (state.currentStep == OnboardingStep.welcome && !isReplay)
              const _ExistingAccountLink(),
            if (state.currentStep != OnboardingStep.welcome)
              OnboardingSecondaryButton(
                label: l10n.onboardingBack,
                onPressed: controller.previous,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showExitConfirmation(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirm = await showPremiumConfirmDialog(
      context: context,
      title: l10n.onboardingExitConfirmTitle,
      content: l10n.onboardingExitConfirmBody,
      cancelText: l10n.onboardingExitConfirmCancel,
      confirmText: l10n.onboardingExitConfirmAction,
      isDanger: false,
    );

    if (confirm != true) return;

    try {
      await ref.read(onboardingReplayActiveProvider.notifier).setActive(false);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.replayOnboardingError),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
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
      OnboardingStep.gender => GenderStep(
        selected: state.gender,
        onSelected: controller.selectGender,
      ),
      OnboardingStep.theme => ThemeStep(
        selectedTheme: selectedTheme,
        onSelected: controller.selectTheme,
      ),
      OnboardingStep.location => LocationStep(
        selectedMode: state.prayerSetupMode,
        onSelected: controller.selectPrayerSetupMode,
      ),
      OnboardingStep.notifications => NotificationStep(
        notificationsEnabled: state.notificationsEnabled,
        notificationPermissionRequested: state.notificationPermissionRequested,
        notificationPermissionGranted: state.notificationPermissionGranted,
        onEnable: controller.enableNotifications,
        onSkip: controller.skipNotifications,
      ),
      OnboardingStep.finish => FinishStep(
        formState: state,
        selectedLocaleCode: selectedLocaleCode,
        selectedTheme: selectedTheme,
      ),
    };
  }
}

/// For someone who already has an account (a new phone, a reinstall): the
/// app no longer opens with a sign-in screen, so this is the way to sign in
/// before the steps. Their data is then restored first and the starter
/// preset is not added next to it. Everyone else just goes on as a guest;
/// signing in stays possible from Settings.
class _ExistingAccountLink extends ConsumerWidget {
  const _ExistingAccountLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authNotifierProvider) is AuthAuthenticated) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            l10n.splashAlreadyHaveAccount,
            style: TextStyle(color: tokens.textSecondary, fontSize: 13),
          ),
        ),
        TextButton(
          key: const ValueKey('onboarding-existing-account-sign-in'),
          onPressed: () => context.push('/auth/signin'),
          child: Text(l10n.splashSignIn),
        ),
      ],
    );
  }
}
