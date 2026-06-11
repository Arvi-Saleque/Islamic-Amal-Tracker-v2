import 'package:flutter/material.dart';
import '../buttons/premium_square_icon_button.dart';
import '../layout/premium_panel.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumDateSwitcher extends StatelessWidget {
  const PremiumDateSwitcher({
    required this.label,
    required this.sublabel,
    required this.onPrevious,
    required this.onNext,
    required this.previousTooltip,
    required this.nextTooltip,
    super.key,
    this.showTodayButton = false,
    this.onToday,
    this.todayLabel,
  });

  final String label;
  final String sublabel;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final String previousTooltip;
  final String nextTooltip;
  final bool showTodayButton;
  final VoidCallback? onToday;
  final String? todayLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumPanel(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          PremiumSquareIconButton(
            icon: Icons.chevron_left_rounded,
            tooltip: previousTooltip,
            onPressed: onPrevious,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  sublabel,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (showTodayButton && onToday != null)
                  TextButton(onPressed: onToday, child: Text(todayLabel ?? '')),
              ],
            ),
          ),
          PremiumSquareIconButton(
            icon: Icons.chevron_right_rounded,
            tooltip: nextTooltip,
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}
