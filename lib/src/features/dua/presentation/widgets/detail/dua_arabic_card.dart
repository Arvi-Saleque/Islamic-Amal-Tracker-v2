import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class DuaArabicCard extends StatelessWidget {
  const DuaArabicCard({required this.arabicText, super.key});

  final String arabicText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return PremiumPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Text(
        arabicText,
        textAlign: TextAlign.right,
        textDirection: TextDirection.rtl,
        style: textTheme.headlineMedium?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w800,
          height: AppLineHeights.arabic,
        ),
      ),
    );
  }
}
