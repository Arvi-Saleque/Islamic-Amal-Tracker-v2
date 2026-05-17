import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';

class DailyAmalMotivationStrip extends StatelessWidget {
  const DailyAmalMotivationStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumMetricChip(
      icon: Icons.favorite_border_rounded,
      label: l10n.onPathOfPleasure,
      color: tokens.secondaryAccent,
    );
  }
}
