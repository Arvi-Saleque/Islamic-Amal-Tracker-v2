import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../models/onboarding_step.dart';
import 'onboarding_step_indicator.dart';

class OnboardingProgressHeader extends StatelessWidget {
  const OnboardingProgressHeader({
    required this.currentStep,
    required this.steps,
    this.onClose,
    super.key,
  });

  final OnboardingStep currentStep;
  final List<OnboardingStep> steps;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = currentStep.accent(tokens);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(currentStep.icon, color: accent, size: AppIconSizes.option),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                currentStep.label(l10n),
                style: textTheme.labelLarge?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (onClose != null)
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: onClose,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                splashRadius: 20,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingStepIndicator(
          count: steps.length,
          selectedIndex: steps.indexOf(currentStep),
          accent: accent,
        ),
      ],
    );
  }
}
