import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class DhikrListTitle extends StatelessWidget {
  const DhikrListTitle({required this.onAddPressed, super.key});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.dhikrList,
            style: textTheme.headlineSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        PremiumSquareIconButton(
          icon: Icons.add_rounded,
          tooltip: l10n.addDhikr,
          color: tokens.dhikr,
          onPressed: onAddPressed,
        ),
      ],
    );
  }
}
