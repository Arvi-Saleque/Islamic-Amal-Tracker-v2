import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../../settings/presentation/widgets/reading_settings_cards.dart'
    show readingBanglaStyle;
import '../../../../core/theme/app_theme_tokens.dart';
import 'search_highlight_text.dart';

/// A reusable meaning display section.
/// Displays the section title with gold/accent styling and meaning text.
class DuaMeaningSection extends ConsumerWidget {
  const DuaMeaningSection({
    required this.title,
    required this.meaning,
    required this.accentColor,
    this.searchQuery = '',
    super.key,
  });

  final String title;
  final String meaning;
  final Color accentColor;
  final String searchQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final reading =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;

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
          text: meaning,
          searchQuery: searchQuery,
          style: readingBanglaStyle(
            textTheme.bodyLarge,
            reading,
            color: tokens.textPrimary,
          ),
          highlightColor: accentColor.withValues(alpha: 0.3),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
