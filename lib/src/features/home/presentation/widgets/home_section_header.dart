import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';

/// Decorative section heading: left accent bar + icon + bold label +
/// optional trailing widget (e.g. "3/5" completion badge).
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    required this.icon,
    required this.label,
    required this.accent,
    super.key,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        // Accent left bar
        Container(
          width: 3,
          height: 20,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Icon(icon, color: accent, size: AppIconSizes.md),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ?trailing,
      ],
    );
  }
}
