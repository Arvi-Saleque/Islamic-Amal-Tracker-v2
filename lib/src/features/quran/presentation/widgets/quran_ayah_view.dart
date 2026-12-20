import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../dua/presentation/widgets/quran_arabic_text.dart';
import '../../data/quran_fonts.dart';
import '../../domain/quran_display.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_word_meanings.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';
import 'quran_star_badge.dart';

/// How the reader draws Arabic.
class QuranTextLook {
  const QuranTextLook({
    required this.font,
    required this.fontSize,
    required this.lineHeight,
  });

  final QuranFont font;
  final double fontSize;
  final double lineHeight;

  String get fontFamily => font.family;

  TextStyle style(Color color) => TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: const ['Hafs', 'NotoNaskhArabic'],
    fontSize: fontSize,
    height: lineHeight,
    color: color,
  );

  /// [text] as this font draws it; the stored text is not changed
  /// (`QuranArabicText.displayTextFor`).
  /// Kitab is made for this Quranic text and draws its marks itself, so
  /// only the standing fatha of "Allah" changes there.
  String display(String text) => font == QuranFont.kitab
      ? QuranArabicText.allahStandingFatha(text)
      : QuranArabicText.displayTextFor(text, fontFamily);
}

/// The ayah's number in Arabic-Indic digits inside the eight-pointed
/// star, where the mushaf has its ۝ sign. Read out as "আয়াত ২৫৫".
class AyahNumberBadge extends StatelessWidget {
  const AyahNumberBadge({required this.number, required this.size, super.key});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final diameter = (size * 1.15).clamp(30.0, 64.0);
    return Semantics(
      label: AppLocalizations.of(
        context,
      ).quranAyahNumberLabel(context.qn(number)),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: SizedBox.square(
          dimension: diameter,
          child: CustomPaint(
            painter: QuranStarPainter(
              color: tokens.quranInk,
              strokeWidth: (diameter / 22).clamp(1.2, 2.4),
              scale: 0.62,
              fill: tokens.quranAccent.withValues(alpha: 0.06),
            ),
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(diameter * 0.22),
                child: FittedBox(
                  child: Text(
                    arabicIndicNumber(number),
                    textDirection: TextDirection.rtl,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: 'NotoNaskhArabic',
                      fontSize: diameter * 0.36,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One ayah's text with its number at the end ([showNumber]). With
/// [onWordTap] each word can be tapped (its index among the ayah's words,
/// pause marks kept with the word before them).
class QuranAyahText extends StatefulWidget {
  const QuranAyahText({
    required this.text,
    required this.number,
    required this.look,
    this.showNumber = true,
    this.onWordTap,
    this.textAlign = TextAlign.start,
    super.key,
  });

  final String text;
  final int number;
  final QuranTextLook look;
  final bool showNumber;
  final void Function(int word)? onWordTap;
  final TextAlign textAlign;

  @override
  State<QuranAyahText> createState() => _QuranAyahTextState();
}

class _QuranAyahTextState extends State<QuranAyahText> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final look = widget.look;
    final onWordTap = widget.onWordTap;
    _disposeRecognizers();
    final List<InlineSpan> body;
    if (onWordTap == null) {
      body = [TextSpan(text: look.display(widget.text))];
    } else {
      final words = quranAyahWords(widget.text, null);
      for (var i = 0; i < words.length; i++) {
        _recognizers.add(TapGestureRecognizer()..onTap = () => onWordTap(i));
      }
      body = [
        for (var i = 0; i < words.length; i++) ...[
          if (i > 0) const TextSpan(text: ' '),
          TextSpan(
            text: look.display(words[i].arabic),
            recognizer: _recognizers[i],
          ),
        ],
      ];
    }
    return Text.rich(
      TextSpan(
        children: [
          ...body,
          if (widget.showNumber) ...[
            const TextSpan(text: ' '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: AyahNumberBadge(
                number: widget.number,
                size: look.fontSize,
              ),
            ),
          ],
        ],
      ),
      textDirection: TextDirection.rtl,
      textAlign: widget.textAlign,
      locale: const Locale('ar'),
      style: look.style(tokens.textPrimary),
    );
  }
}

/// A surah's opening: its name, where it was revealed, its ayahs, then
/// the bismillah (not for 1, where it is ayah 1, nor 9).
class QuranSurahHeader extends StatelessWidget {
  const QuranSurahHeader({
    required this.surah,
    required this.look,
    this.bismillah,
    super.key,
  });

  final SurahInfo surah;
  final QuranTextLook look;

  /// The bismillah split off ayah 1 (`ayahDisplayParts`).
  final String? bismillah;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final meta = [
      surah.isMakki ? l10n.quranMakki : l10n.quranMadani,
      l10n.quranAyahCount(context.qn(surah.ayahCount)),
      if (surah.rukuCount > 0) l10n.quranRukuCount(context.qn(surah.rukuCount)),
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: tokens.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: tokens.borderColor),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tokens.quranSoft, width: 1.5),
          ),
          child: Column(
            children: [
              Text(
                surah.nameAr,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Hafs',
                  fontFamilyFallback: const ['NotoNaskhArabic'],
                  fontSize: 30,
                  height: 1.5,
                  color: tokens.quranInk,
                ),
              ),
              Text(
                l10n.quranSurahName(context.surahName(surah.number)),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                meta,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              if (bismillah != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  look.display(bismillah!),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  locale: const Locale('ar'),
                  style: look.style(tokens.textPrimary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A thin line with labels where a juz, hizb quarter or page starts.
class QuranBoundaryLine extends StatelessWidget {
  const QuranBoundaryLine({required this.boundary, super.key});

  final QuranBoundary boundary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final labels = [
      if (boundary.juz != null) l10n.quranJuzNumber(context.qn(boundary.juz!)),
      if (boundary.hizbQuarter != null)
        context.hizbQuarterLabel(boundary.hizbQuarter!),
      if (boundary.page != null)
        l10n.quranPageNumber(context.qn(boundary.page!)),
    ];
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: tokens.textSecondary,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Divider(color: tokens.dividerColor, height: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(labels.join(' · '), style: style),
          ),
          Expanded(child: Divider(color: tokens.dividerColor, height: 1)),
        ],
      ),
    );
  }
}
