import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class OnboardingSummaryCard extends StatelessWidget {
  const OnboardingSummaryCard({
    required this.items,
    required this.accent,
    super.key,
  });

  final List<String> items;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: accent,
      child: Column(
        children: [
          for (final item in items) ...[
            Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  color: accent,
                  size: AppIconSizes.option,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    item,
                    style: textTheme.bodyMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (item != items.last) const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}
