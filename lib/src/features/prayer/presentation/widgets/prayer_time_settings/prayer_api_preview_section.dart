import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class PrayerApiPreviewSection extends StatelessWidget {
  const PrayerApiPreviewSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumInfoStrip(
      icon: Icons.info_outline_rounded,
      accent: tokens.prayer,
      child: Text(
        l10n.prayerTimeApiSource,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
          height: AppLineHeights.normal,
        ),
      ),
    );
  }
}
