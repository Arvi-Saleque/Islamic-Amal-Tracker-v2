import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../widgets/onboarding_info_card.dart';
import '../widgets/onboarding_summary_card.dart';

class FinishStep extends StatelessWidget {
  const FinishStep({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return ListView(
      children: [
        OnboardingInfoCard(
          icon: Icons.check_circle_outline_rounded,
          title: l10n.onboardingFinishTitle,
          description: l10n.onboardingFinishDescription,
          accent: tokens.successColor,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingSummaryCard(
          accent: tokens.successColor,
          items: [
            l10n.onboardingFinishSummaryPrivacy,
            l10n.onboardingFinishSummaryPrayerTimes,
            l10n.onboardingFinishSummaryRoutine,
          ],
        ),
      ],
    );
  }
}
