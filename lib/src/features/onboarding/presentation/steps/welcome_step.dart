import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../widgets/onboarding_info_card.dart';

class WelcomeStep extends StatelessWidget {
  const WelcomeStep({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Center(
      child: OnboardingInfoCard(
        icon: Icons.mosque_rounded,
        title: l10n.appTitle,
        description: l10n.onboardingWelcomeSubtitle,
        accent: tokens.primaryAccent,
      ),
    );
  }
}
