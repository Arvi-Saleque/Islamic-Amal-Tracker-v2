import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../widgets/onboarding_info_card.dart';

class PrayerRulesStep extends StatelessWidget {
  const PrayerRulesStep({required this.onOpenPrayerSettings, super.key});

  final VoidCallback onOpenPrayerSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return ListView(
      children: [
        OnboardingInfoCard(
          icon: Icons.mosque_outlined,
          title: l10n.onboardingPrayerRulesTitle,
          description: l10n.onboardingPrayerRulesDescription,
          accent: tokens.prayerAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        TextButton.icon(
          onPressed: onOpenPrayerSettings,
          icon: const Icon(Icons.tune_rounded),
          label: Text(l10n.onboardingAdjustPrayerRules),
        ),
      ],
    );
  }
}
