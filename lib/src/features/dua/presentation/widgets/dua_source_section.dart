import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';

/// A reusable source/reference section.
class DuaSourceSection extends StatelessWidget {
  const DuaSourceSection({
    required this.title,
    required this.source,
    required this.accentColor,
    super.key,
  });

  final String title;
  final String source;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(
            color: accentColor,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          source,
          style: textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
