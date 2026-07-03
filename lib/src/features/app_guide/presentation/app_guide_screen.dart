import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'tabs/tutorials_tab.dart';

class AppGuideScreen extends ConsumerWidget {
  const AppGuideScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: l10n.settingsAppGuideTitle,
        subtitle: l10n.settingsAppGuideSubtitle,
        icon: Icons.help_outline_rounded,
        accent: tokens.primaryAccent,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
          style: IconButton.styleFrom(
            backgroundColor: tokens.cardBackgroundSoft,
            foregroundColor: tokens.textPrimary,
          ),
        ),
      ),
      children: const [
        TutorialsTab(),
        SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
