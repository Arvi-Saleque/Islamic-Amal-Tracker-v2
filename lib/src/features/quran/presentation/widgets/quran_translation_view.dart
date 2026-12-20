import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../../settings/presentation/widgets/reading_settings_cards.dart'
    show readingBanglaStyle;
import '../../data/quran_reader_store.dart';
import '../../domain/quran_translation.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';

/// The shown translations of the ayah at [index], under its Arabic. The
/// translator's name sits above each text when more than one is shown,
/// and always for a QuranEnc text (its terms ask for its name, version and
/// source wherever it shows). The text is drawn at the reader's
/// translation size, else the app's Bangla reading size ("লেখা ও পড়া").
///
/// In the reader ([inlineNotes]) the name has a short accent line, and
/// the notes open under the text ("পাদটীকা দেখুন (৩)"); elsewhere they
/// open in a sheet.
class QuranAyahTranslations extends ConsumerWidget {
  const QuranAyahTranslations({
    required this.index,
    required this.translations,
    this.textAlign = TextAlign.start,
    this.inlineNotes = false,
    super.key,
  });

  final int index;
  final List<QuranTranslation> translations;
  final TextAlign textAlign;
  final bool inlineNotes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (translations.isEmpty) return const SizedBox.shrink();
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final style = quranTranslationStyle(context, ref);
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
            if (named || isQuranEncSource(translations[i].info))
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: QuranTranslationLabel(
                  translation: translations[i],
                  accentLine: inlineNotes,
                  textAlign: textAlign,
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: Text.rich(
                quranRichText(translations[i].textAt(index)),
                textAlign: textAlign,
                locale: Locale(translations[i].info.languageCode),
                style: style,
              ),
            ),
            if (translations[i].footnoteAt(index) case final note?)
              if (inlineNotes)
                _InlineNotes(
                  key: ValueKey('notes-${translations[i].info.id}-$index'),
                  translation: translations[i],
                  index: index,
                  note: note,
                )
              else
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
                  label: Text(
                    AppLocalizations.of(context).quranFootnotes,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

/// The reader's translation text style: the reader's own size if set,
/// else the app's Bangla reading size.
TextStyle? quranTranslationStyle(BuildContext context, WidgetRef ref) {
  final tokens = context.tokens;
  final theme = Theme.of(context);
  final reading =
      ref.watch(arabicFontSettingsProvider).value ??
      ArabicFontSettings.defaults;
  final size = ref.watch(
    quranReaderPrefsProvider.select((p) => p.value?.translationSize),
  );
  final base = readingBanglaStyle(
    theme.textTheme.bodyLarge,
    reading,
    color: tokens.textPrimary,
  );
  return size == null ? base : base?.copyWith(fontSize: size);
}

/// "ড. আবু বকর মুহাম্মাদ যাকারিয়া · সংস্করণ ১.১.১ · Source: QuranEnc.com":
/// the translator, and for a QuranEnc text its version and source.
String quranTranslationCredit(
  BuildContext context,
  QuranTranslationInfo info, {
  String? version,
}) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).languageCode;
  final v = (version ?? info.version).trim();
  return [
    info.name(locale),
    if (isQuranEncSource(info) && v.isNotEmpty)
      l10n.quranSourceVersion(context.qn(v)),
    if (isQuranEncSource(info)) l10n.quranSourceQuranEnc,
  ].join(' · ');
}

/// A translation's name (with its QuranEnc credit), a short accent line
/// before it in the reader.
class QuranTranslationLabel extends StatelessWidget {
  const QuranTranslationLabel({
    required this.translation,
    this.accentLine = true,
    this.textAlign = TextAlign.start,
    super.key,
  });

  final QuranTranslation translation;
  final bool accentLine;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Text(
      quranTranslationCredit(
        context,
        translation.info,
        version: translation.version,
      ),
      textAlign: textAlign,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: tokens.quranInk,
        fontWeight: FontWeight.w600,
      ),
    );
    if (!accentLine) return text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 14,
          height: 3,
          margin: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
          decoration: BoxDecoration(
            color: tokens.quranAccent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Flexible(child: text),
      ],
    );
  }
}

/// "পাদটীকা দেখুন (৩) ⌄": the notes open under the translation and close
/// again.
class _InlineNotes extends ConsumerStatefulWidget {
  const _InlineNotes({
    required this.translation,
    required this.index,
    required this.note,
    super.key,
  });

  final QuranTranslation translation;
  final int index;
  final String note;

  @override
  ConsumerState<_InlineNotes> createState() => _InlineNotesState();
}

class _InlineNotesState extends ConsumerState<_InlineNotes> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final count = widget.translation.footnoteCountAt(widget.index);
    final style = quranTranslationStyle(context, ref);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: tokens.quranInk,
            minimumSize: const Size(48, 40),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          ),
          onPressed: () => setState(() => _open = !_open),
          icon: const Icon(Icons.subject_rounded, size: 18),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  l10n.quranFootnotesShow(context.qn(count)),
                  style: theme.textTheme.labelLarge,
                ),
              ),
              AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: const Icon(Icons.expand_more_rounded, size: 18),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: _open
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.md,
                    bottom: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    border: BorderDirectional(
                      start: BorderSide(color: tokens.borderColor, width: 2),
                    ),
                  ),
                  child: Text.rich(
                    quranRichText(widget.note),
                    locale: Locale(widget.translation.info.languageCode),
                    style: style?.copyWith(
                      color: tokens.textSecondary,
                      fontSize: (style.fontSize ?? 16) * 0.9,
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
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
                quranTranslationCredit(
                  sheetContext,
                  translation.info,
                  version: translation.version,
                ),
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
