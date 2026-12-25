import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../domain/amal_challenge.dart';
import 'challenge_detail_screen.dart';
import 'challenge_two_sheet.dart';

/// Lines shown before "আরও Nটি" (the Home card stays short).
const challengeLeftShownMax = 4;

/// "আজকের বাকি আমল" (the owner, 2026-12-25): today's points as a share,
/// how many goals are left and what is left of each, and one button that
/// opens the day's sheet. The app works it out from the day's counts.
class ChallengeRemainingCard extends StatelessWidget {
  const ChallengeRemainingCard({
    required this.challenge,
    required this.day,
    super.key,
  });

  final AmalChallenge challenge;
  final ChallengeDay day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final group = day.group;
    if (group == null) return const SizedBox.shrink();
    final digits = NumberFormat.decimalPattern(l10n.localeName);
    String n(int value) => digits.format(value);
    final left = challengeLeftToday(challenge.partsOf(group), day.dhikrCounts);
    final points = day.points.clamp(0, 100);
    final done = left.isEmpty;

    return Container(
      key: const ValueKey('challenge-two-left'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: done ? tokens.successColor : tokens.borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A small ring with today's points and the day of the
          // challenge, "দিন ৩/৭" (the plan's Home card).
          Row(
            children: [
              SizedBox.square(
                dimension: 60,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.square(
                      dimension: 60,
                      child: CircularProgressIndicator(
                        key: const ValueKey('challenge-two-home-ring'),
                        value: points / 100,
                        strokeWidth: 6,
                        strokeCap: StrokeCap.round,
                        color: done
                            ? tokens.successColor
                            : tokens.primaryAccent,
                        backgroundColor: tokens.progressTrack,
                      ),
                    ),
                    Text(
                      n(points),
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: done ? tokens.successColor : tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.challenge2LeftPercent(n(points)),
                      key: const ValueKey('challenge-two-left-percent'),
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: done ? tokens.successColor : tokens.textPrimary,
                      ),
                    ),
                    if (challenge.indexOf(day.date) case final index?)
                      Text(
                        l10n.challenge2DayOf(n(index + 1), n(challenge.days)),
                        key: const ValueKey('challenge-two-day-of'),
                        style: text.labelLarge?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (done)
            Row(
              children: [
                Icon(Icons.check_circle_rounded, color: tokens.successColor),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.challenge2LeftAllDone,
                    style: text.bodyLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            )
          else ...[
            Text(
              l10n.challenge2LeftCount(n(left.length)),
              key: const ValueKey('challenge-two-left-count'),
              style: text.bodyLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final item in left.take(challengeLeftShownMax))
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6, right: 8),
                      child: Icon(
                        Icons.circle,
                        size: 6,
                        color: tokens.textSecondary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        challengeLeftLine(l10n, item, n),
                        style: text.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (left.length > challengeLeftShownMax)
              Padding(
                padding: const EdgeInsets.only(top: 2, left: 14),
                child: Text(
                  l10n.challenge2LeftMore(
                    n(left.length - challengeLeftShownMax),
                  ),
                  style: text.bodyMedium?.copyWith(color: tokens.textMuted),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('challenge-two-left-button'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () => showChallengeTwoSheet(context, challenge),
                icon: const Icon(Icons.touch_app_rounded),
                label: Text(l10n.challenge2LeftButton),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One line of what is left, "ইস্তিগফার — ৭৫ বার".
String challengeLeftLine(
  AppLocalizations l10n,
  ChallengeLeft item,
  String Function(int) n,
) {
  final key = item.part.key;
  switch (key) {
    case 'miswak':
      return l10n.challenge2LeftWaqt(l10n.challengeShortMiswak, n(item.left));
    case 'fard':
      return l10n.challenge2LeftWaqt(l10n.challengeShortFard, n(item.left));
    case 'jamaat':
      return l10n.challenge2LeftWaqt(l10n.challengeShortJamaat, n(item.left));
    case 'waqt':
      return l10n.challenge2LeftWaqt(l10n.challenge2LeftWaqtName, n(item.left));
    case challengeQuranKey:
      final alt = item.altLeft;
      return alt == null
          ? l10n.challenge2LeftMinutes(
              l10n.challenge2LeftQuranName,
              n(item.left),
            )
          : l10n.challenge2LeftQuranEither(
              l10n.challenge2LeftQuranName,
              n(item.left),
              n(alt),
            );
    default:
      return l10n.challenge2LeftTimes(
        challengeDhikrShortName(l10n, key),
        n(item.left),
      );
  }
}
