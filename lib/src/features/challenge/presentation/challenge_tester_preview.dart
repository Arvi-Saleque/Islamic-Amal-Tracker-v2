import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../data/amal_challenge_service.dart';
import '../domain/amal_challenge.dart';
import 'challenge_habits_screen.dart';
import 'challenge_leaderboard_view.dart';
import 'challenge_remaining_card.dart';
import 'challenge_two_sheet.dart';

/// Opens the tester's look ahead (the owner, 2026-12-25): the parts of
/// challenge 2 that show only while it runs or after it, with today's real
/// ticks as if today were day 3. Only the tester account has the button.
Future<void> openChallengeTesterPreview(
  BuildContext context,
  AmalChallenge challenge,
) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => ChallengeTesterPreviewScreen(challenge: challenge),
    ),
  );
}

/// Nothing here is saved or sent: the counts are read from today's logs
/// ([challengeTwoPreviewDayProvider]), the board rows are made up, and the
/// end screen opens with saving turned off.
class ChallengeTesterPreviewScreen extends ConsumerWidget {
  const ChallengeTesterPreviewScreen({required this.challenge, super.key});

  final AmalChallenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final preview = ref.watch(challengeTwoPreviewDayProvider(challenge.id));

    Widget heading(String value) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(
        value,
        style: text.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: tokens.textPrimary,
        ),
      ),
    );

    final value = preview.value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.challenge2PreviewTitle)),
      body: ListView(
        key: const ValueKey('challenge-tester-preview'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          Text(
            l10n.challenge2PreviewBody,
            style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
          if (preview.isLoading)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (value == null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Text(
                l10n.challenge2PreviewNeedsJoin,
                style: text.bodyMedium?.copyWith(color: tokens.textMuted),
              ),
            )
          else ...[
            heading(l10n.challenge2PreviewHomeCard),
            ChallengeRemainingCard(challenge: value.$1, day: value.$2),
            heading(l10n.challenge2PreviewSheetTop),
            ChallengeTodayTop(challenge: value.$1, day: value.$2),
          ],
          heading(l10n.challenge2PreviewBoard),
          ChallengeBoardPreview(days: challenge.days),
          heading(l10n.challenge2PreviewEnd),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('challenge-tester-preview-habits'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () =>
                  openChallengeHabits(context, challenge, preview: true),
              icon: const Icon(Icons.repeat_rounded),
              label: Text(l10n.challenge2PreviewOpenEnd),
            ),
          ),
        ],
      ),
    );
  }
}
