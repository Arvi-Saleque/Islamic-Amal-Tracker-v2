import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

/// The height of the bottom navigation bar excluding safe area bottom inset.
const double kIamBottomNavHeight = 96.0;
const double kIamFabNavGap = 24.0;
const double kIamFabRightInset = 24.0;

class PremiumBottomNavBar extends StatelessWidget {
  const PremiumBottomNavBar({required this.items, super.key});

  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.elevatedCardBackground,
            borderRadius: BorderRadius.circular(tokens.bottomNavRadius),
            border: Border.all(color: tokens.borderColor),
            boxShadow: context.lightShadows([
              BoxShadow(
                color: tokens.shadowColor.withValues(alpha: 0.10),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ]),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Row(children: items),
          ),
        ),
      ),
    );
  }
}
