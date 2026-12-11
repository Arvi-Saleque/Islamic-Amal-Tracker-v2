import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../tracker/presentation/dhikr/providers/dhikr_daily_progress_provider.dart';
import '../../tracker/presentation/dhikr/widgets/dhikr_dashboard.dart';
import '../data/amal_challenge_service.dart';
import '../data/challenge_cards.dart';
import '../domain/amal_challenge.dart';

/// "আজকের জিকির" on the Home challenge card (the owner, 2026-12-11): a
/// sheet with only the challenge's 6 cards, no new page. They are the Dhikr
/// page's own cards ([DhikrCardList]), so counting, the Fajr/Maghrib times
/// and "করেছিলাম" work exactly as there.
Future<void> showChallengeDhikrSheet(
  BuildContext context,
  AmalChallenge challenge,
) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ChallengeDhikrSheet(challenge: challenge),
  );
}

class ChallengeDhikrSheet extends ConsumerWidget {
  const ChallengeDhikrSheet({required this.challenge, super.key});

  final AmalChallenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayDateProvider);
    // Tags the cards if this app run has not yet (an older build's join).
    ref.watch(challengeCardTaggerProvider(challenge.id));
    final progress = ref.watch(dhikrDailyProgressProvider(today)).value;
    final cards = progress == null
        ? null
        : challengeCards(progress.items, challenge);
    final ids = [
      for (final dhikr in challenge.dhikr)
        if (cards?[dhikr.key] != null) cards![dhikr.key]!.id,
    ];

    // Its own messenger, so a card's "not counted, because..." shows on
    // the sheet and not behind it.
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              Row(
                children: [
                  Icon(
                    Icons.emoji_events_rounded,
                    color: tokens.warning,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.challengeTodayDhikrTitle,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (today.isBefore(challenge.start)) ...[
                Text(
                  l10n.challengeStartsOn(
                    DateFormat(
                      'd MMMM',
                      l10n.localeName,
                    ).format(challenge.start),
                  ),
                  style: text.bodySmall?.copyWith(color: tokens.textMuted),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              Text(
                l10n.challengeTodayDhikrHint,
                style: text.bodySmall?.copyWith(color: tokens.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (progress != null && ids.isEmpty)
                Text(
                  l10n.challengeTodayDhikrEmpty,
                  style: text.bodyMedium?.copyWith(color: tokens.textMuted),
                )
              else
                DhikrCardList(date: today, itemIds: ids),
            ],
          ),
        ),
      ),
    );
  }
}
