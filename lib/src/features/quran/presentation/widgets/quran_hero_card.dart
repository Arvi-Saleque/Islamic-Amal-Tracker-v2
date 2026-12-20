import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_reading_time.dart';
import '../quran_l10n.dart';
import '../quran_open.dart';
import 'quran_look.dart';

/// The top card of the Quran's page: where the user stopped, how much of
/// that surah is read and about how long the rest takes, and one button
/// to go on. Before anything is read it offers Al-Fatihah.
class QuranHeroCard extends ConsumerWidget {
  const QuranHeroCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final lastRead = ref.watch(quranLastReadProvider).value;
    final data = ref.watch(quranDataProvider).value;
    final at = lastRead?.ref ?? const QuranRef(1, 1);
    final surah = data?.surah(at.surah);

    String? meta;
    double? progress;
    int? minutes;
    if (lastRead != null) {
      final parts = <String>[l10n.quranAyahNumberLabel(context.qn(at.ayah))];
      if (data != null && surah != null) {
        final index = data.indexOf(data.clamp(at));
        parts.add(l10n.quranJuzNumber(context.qn(data.juzAt(index))));
        progress = (index - surah.startIndex + 1) / surah.ayahCount;
        minutes = quranMinutesBetween(data, index, surah.endIndex);
      }
      if (lastRead.page > 0) {
        parts.add(l10n.quranPageNumber(context.qn(lastRead.page)));
      }
      meta = parts.join(' · ');
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Stack(
        children: [
          // The app's mosque picture (as on the Dhikr and Reading pages),
          // faded in from the left so the words stay clear.
          PositionedDirectional(
            end: 0,
            top: 0,
            width: 200,
            height: 150,
            child: ExcludeSemantics(
              child: Opacity(
                opacity: 0.35,
                child: ShaderMask(
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Colors.transparent, Colors.black],
                    stops: [0.0, 0.6],
                  ).createShader(rect),
                  blendMode: BlendMode.dstIn,
                  child: Image.asset(
                    'assets/images/home/cover.webp',
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        lastRead == null
                            ? l10n.quranStartHere
                            : l10n.quranWhereYouStopped,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: tokens.quranInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (surah != null)
                      Text(
                        surah.nameAr,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: 'Hafs',
                          fontFamilyFallback: const ['NotoNaskhArabic'],
                          fontSize: 28,
                          height: 1.1,
                          color: tokens.quranInk,
                        ),
                      ),
                  ],
                ),
                Text(
                  context.surahName(at.surah),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  meta ?? l10n.quranStartReadingHint,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                if (progress != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      color: tokens.quranAccent,
                      backgroundColor: tokens.borderColor,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  DefaultTextStyle.merge(
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.quranSurahPercentRead(
                              context.qn((progress * 100).floor()),
                            ),
                          ),
                        ),
                        if (minutes != null)
                          Text(l10n.quranMinutesToFinish(context.qn(minutes))),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: () => openQuranAt(context, ref, at),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: tokens.quranAccent,
                    foregroundColor: tokens.quranOnAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                  label: Text(
                    lastRead == null
                        ? l10n.quranStartNow
                        : l10n.quranContinueReading,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
