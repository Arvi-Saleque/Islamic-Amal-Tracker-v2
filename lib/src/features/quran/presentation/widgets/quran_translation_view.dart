import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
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
              child: Text.rich(
                quranRichText(translations[i].textAt(index)),
                textAlign: textAlign,
                locale: Locale(translations[i].info.languageCode),
                style: readingBanglaStyle(
                  theme.textTheme.bodyLarge,
                  reading,
                  color: tokens.textPrimary,
                ),
              ),
            ),
            if (translations[i].footnoteAt(index) case final note?)
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: tokens.quranInk,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                ),
                onPressed: () => showQuranFootnote(
                  context: context,
                  translation: translations[i],
                  note: note,
                ),
                icon: const Icon(Icons.notes_rounded, size: 18),
                label: Text(AppLocalizations.of(context).quranFootnotes),
              ),
          ],
        ],
      ),
    );
  }
}

/// [text] with its `<b>…</b>` parts bold (QuranEnc writes headings in
/// its notes that way) and `<em>`/`<i>` parts italic (QUL marks
/// references so); any other tag is left out, the words kept.
TextSpan quranRichText(String text) {
  final spans = <TextSpan>[];
  var bold = false;
  var italic = false;
  var at = 0;
  final tag = RegExp(r'<(/?)([a-zA-Z]+)[^>]*>');
  TextStyle? style() => bold || italic
      ? TextStyle(
          fontWeight: bold ? FontWeight.w700 : null,
          fontStyle: italic ? FontStyle.italic : null,
        )
      : null;
  for (final m in tag.allMatches(text)) {
    if (m.start > at) {
      spans.add(TextSpan(text: text.substring(at, m.start), style: style()));
    }
    final open = m.group(1)!.isEmpty;
    switch (m.group(2)!.toLowerCase()) {
      case 'b' || 'strong':
        bold = open;
      case 'em' || 'i':
        italic = open;
    }
    at = m.end;
  }
  if (at < text.length) {
    spans.add(TextSpan(text: text.substring(at), style: style()));
  }
  return TextSpan(children: spans);
}

/// The translator's notes on one ayah, in a sheet.
Future<void> showQuranFootnote({
  required BuildContext context,
  required QuranTranslation translation,
  required String note,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => Consumer(
      builder: (sheetContext, ref, _) {
        final tokens = sheetContext.tokens;
        final theme = Theme.of(sheetContext);
        final l10n = AppLocalizations.of(sheetContext);
        final reading =
            ref.watch(arabicFontSettingsProvider).value ??
            ArabicFontSettings.defaults;
        final locale = Localizations.localeOf(sheetContext).languageCode;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.95,
          builder: (sheetContext, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              Text(
                l10n.quranFootnotes,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                translation.info.name(locale),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: tokens.quranInk,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text.rich(
                quranRichText(note),
                locale: Locale(translation.info.languageCode),
                style: readingBanglaStyle(
                  theme.textTheme.bodyLarge,
                  reading,
                  color: tokens.textPrimary,
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
