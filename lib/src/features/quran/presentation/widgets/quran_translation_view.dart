import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../../settings/presentation/widgets/reading_settings_cards.dart'
    show readingBanglaStyle;
import '../../data/quran_reader_store.dart';
import '../../domain/quran_translation.dart';
import '../quran_l10n.dart';
import 'quran_footnote_view.dart';
import 'quran_look.dart';

/// The shown translations of the ayah at [index], under its Arabic. The
/// translator's name sits above each text when more than one is shown,
/// and always for a QuranEnc text. The text is drawn at the reader's
/// translation size, else the app's Bangla reading size ("লেখা ও পড়া").
///
/// In the reader ([inReader]) the name is clean, with an ⓘ that opens the
/// translation's details (version and source live there, QuranEnc's
/// credit included); the note marks "[১]" in the text are buttons that
/// open that note, and "পাদটীকা (৩)" under the text opens them all. The
/// notes never open inside the reader, so the reading keeps its place.
/// Elsewhere the name carries the full credit and the notes open by a
/// button.
class QuranAyahTranslations extends ConsumerWidget {
  const QuranAyahTranslations({
    required this.index,
    required this.translations,
    this.textAlign = TextAlign.start,
    this.inReader = false,
    super.key,
  });

  final int index;
  final List<QuranTranslation> translations;
  final TextAlign textAlign;
  final bool inReader;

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
            if (i > 0)
              inReader
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      child: Divider(
                        color: tokens.dividerColor.withValues(alpha: 0.7),
                        height: 1,
                      ),
                    )
                  : const SizedBox(height: AppSpacing.md),
            if (named || isQuranEncSource(translations[i].info))
              Padding(
                padding: EdgeInsets.only(
                  bottom: inReader ? AppSpacing.sm : AppSpacing.xs,
                ),
                child: inReader
                    ? _ReaderTranslationName(
                        translation: translations[i],
                        index: index,
                      )
                    : QuranTranslationLabel(
                        translation: translations[i],
                        accentLine: false,
                        textAlign: textAlign,
                      ),
              ),
            if (inReader)
              _ReaderTranslationText(
                translation: translations[i],
                index: index,
                style: style,
              )
            else ...[
              SizedBox(
                width: double.infinity,
                child: Text.rich(
                  quranRichText(translations[i].textAt(index)),
                  textAlign: textAlign,
                  locale: Locale(translations[i].info.languageCode),
                  style: style,
                ),
              ),
              if (translations[i].footnoteAt(index) != null)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: tokens.quranInk,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                  ),
                  onPressed: () => showQuranFootnotes(
                    context: context,
                    translation: translations[i],
                    index: index,
                  ),
                  icon: const Icon(Icons.notes_rounded, size: 18),
                  label: Text(
                    AppLocalizations.of(context).quranFootnotes,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

/// "— ড. আবু বকর মুহাম্মাদ যাকারিয়া ⓘ": the name, and the details behind
/// a tap on it or on the ⓘ.
class _ReaderTranslationName extends StatelessWidget {
  const _ReaderTranslationName({
    required this.translation,
    required this.index,
  });

  final QuranTranslation translation;
  final int index;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final name = translation.info.name(locale);
    return Semantics(
      button: true,
      label: '$name, ${l10n.quranTranslationInfo}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => showQuranTranslationInfo(
          context: context,
          translation: translation,
          index: index,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: QuranAccentName(
            name: name,
            trailing: Padding(
              padding: const EdgeInsetsDirectional.only(start: AppSpacing.sm),
              child: Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: tokens.quranInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The translation in the reader: its note marks as small buttons on a
/// soft background, and "পাদটীকা (৩) ›" under it when it has notes.
class _ReaderTranslationText extends StatelessWidget {
  const _ReaderTranslationText({
    required this.translation,
    required this.index,
    required this.style,
  });

  final QuranTranslation translation;
  final int index;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final text = translation.textAt(index);
    final notes = translation.footnoteListAt(index);
    final spans = <InlineSpan>[];
    if (notes.isEmpty) {
      spans.add(quranRichText(text));
    } else {
      var at = 0;
      for (final m in quranFootnoteMark.allMatches(text)) {
        if (m.start > at) spans.add(quranRichText(text.substring(at, m.start)));
        final number = quranMarkNumber(m.group(1)!);
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _NoteMark(
              label: m.group(1)!,
              style: style,
              onTap: () => showQuranFootnotes(
                context: context,
                translation: translation,
                index: index,
                number: number,
              ),
            ),
          ),
        );
        at = m.end;
      }
      if (at < text.length) spans.add(quranRichText(text.substring(at)));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Text.rich(
            TextSpan(children: spans),
            locale: Locale(translation.info.languageCode),
            style: style,
          ),
        ),
        if (notes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: _NotesButton(
              count: notes.length,
              onTap: () => showQuranFootnotes(
                context: context,
                translation: translation,
                index: index,
              ),
            ),
          ),
      ],
    );
  }
}

/// "[১]" in the text: a small soft button that opens that note.
class _NoteMark extends StatelessWidget {
  const _NoteMark({
    required this.label,
    required this.style,
    required this.onTap,
  });

  final String label;
  final TextStyle? style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final size = style?.fontSize ?? 16;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).quranFootnoteN(label),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.quranAccent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                '[$label]',
                style: style?.copyWith(
                  fontSize: size * 0.85,
                  height: 1.3,
                  color: tokens.quranInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "≡ পাদটীকা (৩) ›": all of the ayah's notes, in their sheet.
class _NotesButton extends StatelessWidget {
  const _NotesButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Material(
      color: tokens.quranSoft,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.notes_rounded, size: 20, color: tokens.quranInk),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    l10n.quranFootnotesCount(context.qn(count)),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: tokens.quranInk,
                ),
              ],
            ),
          ),
        ),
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
  final height = ref.watch(
    quranReaderPrefsProvider.select(
      (p) => (p.value ?? const QuranReaderPrefs()).translationLineHeight,
    ),
  );
  final base = readingBanglaStyle(
    theme.textTheme.bodyLarge,
    reading,
    color: tokens.textPrimary,
  )?.copyWith(height: height);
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
