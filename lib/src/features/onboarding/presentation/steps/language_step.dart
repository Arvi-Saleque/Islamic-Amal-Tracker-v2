import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../widgets/onboarding_choice_card.dart';

class LanguageStep extends StatelessWidget {
  const LanguageStep({
    required this.selectedLocaleCode,
    required this.onSelected,
    super.key,
  });

  final String? selectedLocaleCode;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return ListView(
      children: [
        OnboardingChoiceCard(
          icon: Icons.language_rounded,
          title: l10n.onboardingUseSystemLanguage,
          description: l10n.onboardingUseSystemLanguageDescription,
          selected: selectedLocaleCode == null,
          onTap: () => onSelected(null),
          accent: tokens.infoColor,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.translate_rounded,
          title: l10n.onboardingEnglish,
          description: l10n.onboardingEnglishDescription,
          selected: selectedLocaleCode == 'en',
          onTap: () => onSelected('en'),
          accent: tokens.infoColor,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.translate_rounded,
          title: l10n.onboardingBangla,
          description: l10n.onboardingBanglaDescription,
          selected: selectedLocaleCode == 'bn',
          onTap: () => onSelected('bn'),
          accent: tokens.infoColor,
        ),
      ],
    );
  }
}
