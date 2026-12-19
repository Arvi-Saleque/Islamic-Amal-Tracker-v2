import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import '../quran_open.dart';

/// "প্রতিদিনের সূরা": quick ways into the surahs and the ayah people read
/// at set times (Al-Kahf on Friday, Al-Mulk and As-Sajdah before sleep,
/// Ayat al-Kursi after prayer, Ya-Sin).
class QuranDailySurahs extends ConsumerWidget {
  const QuranDailySurahs({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final items = <(String, String, QuranRef, bool)>[
      (
        context.surahName(18),
        l10n.quranWhenFriday,
        const QuranRef(18, 1),
        false,
      ),
      (
        context.surahName(67),
        l10n.quranWhenBeforeSleep,
        const QuranRef(67, 1),
        false,
      ),
      (
        l10n.quranAyatulKursi,
        l10n.quranWhenAfterPrayer,
        const QuranRef(2, 255),
        true,
      ),
      (
        context.surahName(32),
        l10n.quranWhenBeforeSleep,
        const QuranRef(32, 1),
        false,
      ),
      (
        context.surahName(36),
        l10n.quranWhenAnyTime,
        const QuranRef(36, 1),
        false,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: Text(
            l10n.quranDailySurahs,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: Row(
            children: [
              for (final (name, time, target, highlight) in items)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                  child: Material(
                    color: tokens.cardBackground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: tokens.borderColor),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => openQuranAt(
                        context,
                        ref,
                        target,
                        highlight: highlight,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 52),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                time,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
