import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import 'counter_button.dart';

class CounterButtons extends StatelessWidget {
  const CounterButtons({
    required this.onMinusOne,
    required this.onPlusOne,
    required this.onPlusTen,
    super.key,
  });

  final VoidCallback onMinusOne;
  final VoidCallback onPlusOne;
  final VoidCallback onPlusTen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Row(
      children: [
        Expanded(
          child: CounterButton(
            label: '-1',
            icon: Icons.remove_rounded,
            color: tokens.dhikr,
            onTap: onMinusOne,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: 2,
          child: CounterButton(
            label: l10n.plusOne,
            icon: Icons.add_rounded,
            color: tokens.dhikr,
            onTap: onPlusOne,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: CounterButton(
            label: '+10',
            icon: Icons.add_circle_outline_rounded,
            color: tokens.dhikr,
            onTap: onPlusTen,
          ),
        ),
      ],
    );
  }
}
