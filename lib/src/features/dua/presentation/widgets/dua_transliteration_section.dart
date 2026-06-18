import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'search_highlight_text.dart';

/// A reusable transliteration/pronunciation section.
/// Displays the title and italicized transliteration text.
class DuaTransliterationSection extends StatelessWidget {
  const DuaTransliterationSection({
    required this.title,
    required this.transliteration,
    required this.accentColor,
    this.searchQuery = '',
    super.key,
  });

  final String title;
  final String transliteration;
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
        SearchHighlightText(
          text: transliteration,
          searchQuery: searchQuery,
          style: textTheme.bodyLarge?.copyWith(
            color: tokens.textSecondary,
            height: AppLineHeights.relaxed,
            fontStyle: FontStyle.italic,
            fontSize: 14.5,
          ),
          highlightColor: accentColor.withValues(alpha: 0.3),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
