import 'package:flutter/material.dart';
import '../layout/premium_panel.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumInfoStrip extends StatelessWidget {
  const PremiumInfoStrip({
    required this.icon,
    required this.child,
    super.key,
    this.accent,
  });

  final IconData icon;
  final Widget child;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return PremiumPanel(
      background: effectiveAccent.withValues(alpha: 0.06),
      accent: effectiveAccent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: effectiveAccent, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: child),
        ],
      ),
    );
  }
}
