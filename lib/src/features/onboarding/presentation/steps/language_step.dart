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
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      children: [
        Text(
          l10n.onboardingLanguageTitle,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.onboardingLanguageSubtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
            height: AppLineHeights.normal,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        // Bangla first: the app's default (2026-11-21); with nothing
        // chosen yet it is the one ticked.
        OnboardingChoiceCard(
          icon: Icons.language_rounded,
          title: l10n.onboardingBangla,
          description: l10n.onboardingBanglaDescription,
          selected: selectedLocaleCode != 'en',
          onTap: () => onSelected('bn'),
          accent: tokens.primaryAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.translate_rounded,
          title: l10n.onboardingEnglish,
          description: l10n.onboardingEnglishDescription,
          selected: selectedLocaleCode == 'en',
          onTap: () => onSelected('en'),
          accent: tokens.primaryAccent,
        ),
      ],
    );
  }
}
