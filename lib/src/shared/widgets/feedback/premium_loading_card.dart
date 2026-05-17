import 'package:flutter/material.dart';
import '../cards/premium_card.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumLoadingCard extends StatelessWidget {
  const PremiumLoadingCard({super.key, this.accentColor});

  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = accentColor ?? tokens.primaryAccent;

    return PremiumCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(child: CircularProgressIndicator(color: accent)),
      ),
    );
  }
}
