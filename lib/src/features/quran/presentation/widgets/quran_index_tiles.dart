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
    super.key,
  });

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
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        margin: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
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
                      if (pill != null) QuranPill(label: pill!),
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
          ],
        ),
      ),
    );
  }
}

/// A small accent pill, like "পড়ছেন".
class QuranPill extends StatelessWidget {
  const QuranPill({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: tokens.quranInk,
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
    final start = data.juzStart(juz);
    final page = data.pageAt(data.indexOf(start));
    return QuranIndexRow(
      number: context.qn(juz),
      title: l10n.quranJuzNumber(context.qn(juz)),
      subtitle: [
        l10n.quranStartsFrom(
          '${context.surahName(start.surah)} ${context.qn(start.ayah)}',
        ),
        l10n.quranPageNumber(context.qn(page)),
      ].join(' · '),
      pill: readingNow ? l10n.quranReadingNow : null,
      onTap: onTap,
    );
  }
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
