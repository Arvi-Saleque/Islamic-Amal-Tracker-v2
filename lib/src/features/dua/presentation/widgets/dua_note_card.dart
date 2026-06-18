import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'search_highlight_text.dart';

/// A reusable note card with an icon decoration.
/// Used to display benefits, virtues, or tips for reciting the Dua.
class DuaNoteCard extends StatelessWidget {
  const DuaNoteCard({
    required this.title,
    required this.note,
    required this.accentColor,
    this.searchQuery = '',
    super.key,
  });

  final String title;
  final String note;
  final Color accentColor;
  final String searchQuery;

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
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.15),
              width: 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                color: accentColor,
                size: AppIconSizes.md,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: SearchHighlightText(
                  text: note,
                  searchQuery: searchQuery,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    height: AppLineHeights.normal,
                    fontSize: 13.5,
                  ),
                  highlightColor: accentColor.withValues(alpha: 0.3),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
