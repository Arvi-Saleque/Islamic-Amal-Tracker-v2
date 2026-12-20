import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';
import 'quran_star_badge.dart';

/// One row of the Quran's lists: star number, title with an optional
/// pill, a line under it, and an optional Arabic name at the end.
class QuranIndexRow extends StatelessWidget {
  const QuranIndexRow({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.arabic,
    this.pill,
    this.highlighted = false,
    this.chevron = false,
    super.key,
  });

  /// Tints the row (the para being read).
  final bool highlighted;

  /// A "›" at the end, with [pill] shown beside it instead of the title.
  final bool chevron;

  final String number;
  final String title;
  final String subtitle;
  final String? arabic;
  final String? pill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final pillAtEnd = chevron && pill != null;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        margin: EdgeInsets.symmetric(
          horizontal: highlighted ? tokens.pagePadding / 2 : tokens.pagePadding,
          vertical: highlighted ? AppSpacing.xs : 0,
        ),
        padding: EdgeInsets.symmetric(
          vertical: AppSpacing.sm,
          horizontal: highlighted ? tokens.pagePadding / 2 : 0,
        ),
        decoration: highlighted
            ? BoxDecoration(
                color: tokens.quranSoft,
                borderRadius: BorderRadius.circular(18),
              )
            : BoxDecoration(
                border: Border(bottom: BorderSide(color: tokens.dividerColor)),
              ),
        child: Row(
          children: [
            QuranStarBadge(
              label: number,
              color: tokens.quranInk,
              textStyle: theme.textTheme.labelLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (pill != null && !pillAtEnd) QuranPill(label: pill!),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (arabic != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Text(
                arabic!,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Hafs',
                  fontFamilyFallback: const ['NotoNaskhArabic'],
                  fontSize: 22,
                  color: tokens.textPrimary,
                ),
              ),
            ],
            if (pillAtEnd) ...[
              const SizedBox(width: AppSpacing.sm),
              QuranPill(label: pill!, filled: true),
            ],
            if (chevron) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.chevron_right_rounded, color: tokens.textSecondary),
            ],
          ],
        ),
      ),
    );
  }
}

/// A small accent pill, like "পড়ছেন".
class QuranPill extends StatelessWidget {
  const QuranPill({required this.label, this.filled = false, super.key});

  final String label;

  /// The accent filled in (on a tinted row), not the soft tint.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        color: filled ? tokens.quranAccent : tokens.quranSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: filled ? tokens.quranOnAccent : tokens.quranInk,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class QuranSurahTile extends StatelessWidget {
  const QuranSurahTile({
    required this.surah,
    required this.onTap,
    this.readingNow = false,
    super.key,
  });

  final SurahInfo surah;
  final VoidCallback onTap;
  final bool readingNow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return QuranIndexRow(
      number: context.qn(surah.number),
      title: context.surahName(surah.number),
      subtitle: [
        surah.isMakki ? l10n.quranMakki : l10n.quranMadani,
        l10n.quranAyahCount(context.qn(surah.ayahCount)),
      ].join(' · '),
      arabic: surah.nameAr,
      pill: readingNow ? l10n.quranReadingNow : null,
      onTap: onTap,
    );
  }
}

class QuranJuzTile extends StatelessWidget {
  const QuranJuzTile({
    required this.juz,
    required this.data,
    required this.onTap,
    this.readingNow = false,
    super.key,
  });

  final int juz;
  final QuranData data;
  final VoidCallback onTap;
  final bool readingNow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (from, to) = quranJuzPages(data, juz);
    return QuranIndexRow(
      number: context.qn(juz),
      title: l10n.quranJuzNumber(context.qn(juz)),
      subtitle: l10n.quranJuzPages(context.qn(from), context.qn(to)),
      pill: readingNow ? l10n.quranReadingNow : null,
      highlighted: readingNow,
      chevron: true,
      onTap: onTap,
    );
  }
}

/// The first and last page of [juz] (a page shared with the next para
/// counts for this one too).
(int, int) quranJuzPages(QuranData data, int juz) {
  final from = data.pageAt(data.indexOf(data.juzStart(juz)));
  if (juz >= data.metadata.juzStarts.length) return (from, data.pages);
  final nextStart = data.indexOf(data.juzStart(juz + 1));
  return (from, data.pageAt(nextStart - 1));
}

class QuranPageTile extends StatelessWidget {
  const QuranPageTile({
    required this.page,
    required this.data,
    required this.onTap,
    this.readingNow = false,
    super.key,
  });

  final int page;
  final QuranData data;
  final VoidCallback onTap;
  final bool readingNow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final start = data.pageStart(page);
    final index = data.indexOf(start);
    return QuranIndexRow(
      number: context.qn(page),
      title: l10n.quranPageNumber(context.qn(page)),
      subtitle: [
        l10n.quranStartsFrom(
          '${context.surahName(start.surah)} ${context.qn(start.ayah)}',
        ),
        l10n.quranJuzNumber(context.qn(data.juzAt(index))),
      ].join(' · '),
      pill: readingNow ? l10n.quranReadingNow : null,
      onTap: onTap,
    );
  }
}
