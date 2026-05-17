import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class KazaEncouragementCard extends StatelessWidget {
  const KazaEncouragementCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return PremiumInfoStrip(
      icon: Icons.volunteer_activism_rounded,
      accent: tokens.prayer,
      child: Text(
        l10n.kazaEncouragement,
        style: textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
          height: 1.5,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}
