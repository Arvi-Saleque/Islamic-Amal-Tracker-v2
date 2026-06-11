import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';

/// A reusable meaning display section.
/// Displays the section title with gold/accent styling and meaning text.
class DuaMeaningSection extends StatelessWidget {
  const DuaMeaningSection({
    required this.title,
    required this.meaning,
    required this.accentColor,
    super.key,
  });

  final String title;
  final String meaning;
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
          meaning,
          style: textTheme.bodyLarge?.copyWith(
            color: tokens.textPrimary,
            height: AppLineHeights.relaxed,
            fontSize: 14.5,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
