import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import '../quran_navigation.dart';

/// "পড়া চালিয়ে যান: সূরা আল-কাহফ, আয়াত ৪৫". With nothing read yet it
/// offers to start at Al-Fatihah, unless [hideWhenNew] (Home).
class QuranContinueCard extends ConsumerWidget {
  const QuranContinueCard({this.hideWhenNew = false, super.key});

  final bool hideWhenNew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final lastRead = ref.watch(quranLastReadProvider).value;
    if (lastRead == null && hideWhenNew) return const SizedBox.shrink();

    final title = lastRead == null
        ? l10n.quranStartReading
        : l10n.quranContinueReading;
    final subtitle = lastRead == null
        ? l10n.quranStartReadingHint
        : [
            context.surahAyahLabel(lastRead.ref),
            if (lastRead.page > 0)
              l10n.quranPageNumber(context.qn(lastRead.page)),
          ].join(' · ');
    final start = lastRead?.ref ?? const QuranRef(1, 1);

    return Material(
      color: Color.lerp(tokens.cardBackground, tokens.dua, 0.08),
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        onTap: () => openQuranReader(context, start),
        child: Container(
          padding: EdgeInsets.all(tokens.cardPadding),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: tokens.dua.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: tokens.dua.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(tokens.iconBadgeRadius),
                ),
                child: Icon(Icons.auto_stories_rounded, color: tokens.dua),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: tokens.dua),
            ],
          ),
        ),
      ),
    );
  }
}

/// Home's "পড়া চালিয়ে যান" (quran.md, part 1, 2): only once the user has
/// read in the reader, so Home is not longer for those who have not.
class HomeQuranContinueCard extends ConsumerWidget {
  const HomeQuranContinueCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastRead = ref.watch(quranLastReadProvider).value;
    if (lastRead == null) return const SizedBox.shrink();
    return const Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.md),
      child: QuranContinueCard(),
    );
  }
}
