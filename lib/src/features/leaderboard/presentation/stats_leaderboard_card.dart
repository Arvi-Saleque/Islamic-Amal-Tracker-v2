import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/app_tones.dart';
import '../../prayer/domain/prayer_gender.dart';
import '../../prayer/presentation/widgets/prayer_gender_choices.dart';
import '../application/leaderboard_providers.dart';
import '../domain/leaderboard_period.dart';
import 'leaderboard_screen.dart';
import 'leaderboard_widgets.dart';

/// The leaderboard in short on the Stats page (the owner, 2026-12-19): this
/// week's place on each of the member's boards, in the same card style as
/// the page's other cards. A brother sees only the brothers' boards, a
/// sister only the sisters'. Without ভাই / বোন a tap asks first; a tap
/// opens the full board.
class StatsLeaderboardCard extends ConsumerWidget {
  const StatsLeaderboardCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(leaderboardEnabledProvider)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final signedIn = ref.watch(leaderboardSignedInProvider);
    final gender = ref.watch(leaderboardGenderProvider);

    Widget body;
    VoidCallback onTap;
    if (!signedIn) {
      body = _Message(
        text: l10n.leaderboardSignInBody,
        action: l10n.leaderboardSignIn,
      );
      onTap = () => context.push('/auth/signin');
    } else if (gender == null) {
      body = _Message(
        text: l10n.leaderboardGenderBody,
        action: l10n.leaderboardGenderButton,
      );
      onTap = () async {
        final picked = await askPrayerGender(context, ref);
        if (picked != null && context.mounted) {
          await openLeaderboard(context);
        }
      };
    } else {
      final status = ref.watch(leaderboardStatusProvider);
      final joined = status.value?.joined ?? false;
      body = status.isLoading && !status.hasValue
          ? const _Loading()
          : joined
          ? _Boards(gender: gender)
          : _Message(
              text: status.hasError
                  ? l10n.leaderboardError
                  : l10n.leaderboardJoinBody,
              action: status.hasError
                  ? l10n.leaderboardRetry
                  : l10n.leaderboardJoin,
            );
      onTap = status.hasError
          ? () => ref.read(leaderboardActionsProvider).refresh()
          : () => openLeaderboard(context);
    }

    return _CardFrame(onTap: onTap, child: body);
  }
}

class _CardFrame extends StatelessWidget {
  const _CardFrame({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      key: const ValueKey('stats-leaderboard-card'),
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Material(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: tokens.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: tone.tint,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.leaderboard_rounded,
                        color: tone.solid,
                        size: AppIconSizes.md,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.leaderboardTitle,
                            style: text.titleSmall?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            l10n.leaderboardCardWeek,
                            style: text.bodySmall?.copyWith(
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: tokens.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.action});

  final String text;
  final String action;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          action,
          style: textTheme.labelLarge?.copyWith(
            color: tokens.primaryAccent,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.tokens.primaryAccent,
          ),
        ),
      ),
    );
  }
}

/// This week on each of the member's boards: name, place of how many, score.
class _Boards extends ConsumerWidget {
  const _Boards({required this.gender});

  final PrayerGender gender;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(leaderboardStatusProvider).value;
    final boards = boardsFor(status?.gender ?? gender);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final board in boards) ...[
          _BoardLine(board: board),
          if (board != boards.last) const SizedBox(height: AppSpacing.sm),
        ],
        if (status?.mode.value == 'self') ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.leaderboardOnlyYou,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.tokens.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class _BoardLine extends ConsumerWidget {
  const _BoardLine({required this.board});

  final LeaderboardBoard board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final summary = ref.watch(
      leaderboardSummaryProvider((
        board: board,
        period: LeaderboardPeriod.week,
      )),
    );
    final me = summary.value?.me;
    final people = summary.value?.people ?? 0;
    return Row(
      key: ValueKey('stats-leaderboard-${board.value}'),
      children: [
        if (me != null)
          LeaderboardPlaceTag(place: me.place)
        else
          Icon(leaderboardBoardIcon(board), color: tokens.textSecondary),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                leaderboardBoardName(l10n, board),
                style: text.bodyMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (me != null)
                Text(
                  leaderboardDigits(
                    l10n,
                    l10n.leaderboardPlaceOf('${me.place}', '$people'),
                  ),
                  style: text.bodySmall?.copyWith(color: tokens.textMuted),
                ),
            ],
          ),
        ),
        if (me != null)
          Text(
            leaderboardScoreText(l10n, board, me.score),
            style: text.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          )
        else if (summary.isLoading)
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: tokens.primaryAccent,
            ),
          ),
      ],
    );
  }
}
