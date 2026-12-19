import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../../settings/presentation/widgets/reading_settings_cards.dart'
    show readingBanglaStyle;
import '../../domain/quran_translation.dart';
import 'quran_look.dart';

/// The shown translations of the ayah at [index], under its Arabic. The
/// translator's name sits above each text when more than one is shown.
/// The text is drawn at the app's Bangla reading size ("লেখা ও পড়া").
class QuranAyahTranslations extends ConsumerWidget {
  const QuranAyahTranslations({
    required this.index,
    required this.translations,
    this.textAlign = TextAlign.start,
    super.key,
  });

  final int index;
  final List<QuranTranslation> translations;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (translations.isEmpty) return const SizedBox.shrink();
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final reading =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final locale = Localizations.localeOf(context).languageCode;
    final named = translations.length > 1;
    final crossAlign = textAlign == TextAlign.center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: crossAlign,
        children: [
          for (var i = 0; i < translations.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            if (named)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  translations[i].info.name(locale),
                  textAlign: textAlign,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tokens.quranInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: Text(
                translations[i].textAt(index),
                textAlign: textAlign,
                locale: Locale(translations[i].info.languageCode),
                style: readingBanglaStyle(
                  theme.textTheme.bodyLarge,
                  reading,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
