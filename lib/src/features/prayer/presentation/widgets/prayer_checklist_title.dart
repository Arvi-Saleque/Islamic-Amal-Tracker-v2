import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';

class PrayerChecklistTitle extends StatelessWidget {
  const PrayerChecklistTitle({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
      children: [
        Text(
          title,
          style: textTheme.headlineSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: Divider(color: tokens.warning.withValues(alpha: 0.5)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: tokens.warning,
                  size: AppIconSizes.md,
                ),
              ),
              Expanded(
                child: Divider(color: tokens.warning.withValues(alpha: 0.5)),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Icon(Icons.menu_book_rounded, color: tokens.warning),
      ],
    );
  }
}
