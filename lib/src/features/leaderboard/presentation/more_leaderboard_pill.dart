import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/app_tones.dart';
import '../../prayer/presentation/widgets/prayer_gender_choices.dart';
import '../application/leaderboard_providers.dart';
import '../domain/leaderboard_period.dart';
import 'leaderboard_screen.dart';
import 'leaderboard_widgets.dart';

/// The leaderboard in one line for the More page's progress card
/// (the owner, 2026-12-20): a trophy, "লিডারবোর্ড" and this week's score on
/// the member's main board. Signed out, without ভাই / বোন or not joined yet
/// it shows the step to take instead, and a tap does what the Stats card's
/// tap does. Nothing shows while the leaderboard is turned off.
class MoreLeaderboardPill extends ConsumerWidget {
  const MoreLeaderboardPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(leaderboardEnabledProvider)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final signedIn = ref.watch(leaderboardSignedInProvider);
    final gender = ref.watch(leaderboardGenderProvider);

    String value;
    VoidCallback onTap;
    if (!signedIn) {
      value = l10n.leaderboardSignIn;
      onTap = () => context.push('/auth/signin');
    } else if (gender == null) {
      value = l10n.leaderboardGenderButton;
      onTap = () async {
        final picked = await askPrayerGender(context, ref);
        if (picked != null && context.mounted) {
          await openLeaderboard(context);
        }
      };
    } else {
      final status = ref.watch(leaderboardStatusProvider);
      if (status.hasError && !status.hasValue) {
        value = l10n.leaderboardRetry;
        onTap = () => ref.read(leaderboardActionsProvider).refresh();
      } else {
        onTap = () => openLeaderboard(context);
        final current = status.value;
        if (current == null) {
          value = '…';
        } else if (!current.joined) {
          value = l10n.leaderboardJoin;
        } else {
          value = _score(ref, l10n, boardsFor(current.gender ?? gender));
        }
      }
    }
    return _Pill(value: value, onTap: onTap);
  }

  String _score(
    WidgetRef ref,
    AppLocalizations l10n,
    List<LeaderboardBoard> boards,
  ) {
    if (boards.isEmpty) return '…';
    final board = boards.first;
    final me = ref
        .watch(
          leaderboardSummaryProvider((
            board: board,
            period: LeaderboardPeriod.week,
          )),
        )
        .value
        ?.me;
    if (me == null) return '…';
    return leaderboardScoreText(l10n, board, me.score);
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.worship;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      label: '${l10n.leaderboardTitle}, $value',
      excludeSemantics: true,
      child: Material(
        key: const ValueKey('more-leaderboard-pill'),
        color: tone.tint,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: tone.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
              child: Row(
                children: [
                  Icon(Icons.emoji_events_rounded, color: tone.solid, size: 32),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.leaderboardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          value,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
