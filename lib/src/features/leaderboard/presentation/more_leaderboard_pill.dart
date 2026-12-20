import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/app_tones.dart';
import '../application/leaderboard_providers.dart';
import '../domain/leaderboard_period.dart';
import 'leaderboard_widgets.dart';

/// The leaderboard's line on the More page's own row (the owner,
/// 2026-12-20: "আমার অগ্রগতি" shows only the member's own figures, so the
/// leaderboard left that card): this week's score on the member's main
/// board, or the step still to take. Null while the leaderboard is off.
/// A tap always opens the leaderboard, which asks for what is missing.
String? moreLeaderboardLine(WidgetRef ref, AppLocalizations l10n) {
  if (!ref.watch(leaderboardEnabledProvider)) return null;
  if (!ref.watch(leaderboardSignedInProvider)) return l10n.leaderboardSignIn;
  final gender = ref.watch(leaderboardGenderProvider);
  if (gender == null) return l10n.leaderboardGenderButton;
  final status = ref.watch(leaderboardStatusProvider);
  if (status.hasError && !status.hasValue) return l10n.leaderboardRetry;
  final current = status.value;
  if (current == null) return '…';
  if (!current.joined) return l10n.leaderboardJoin;
  final boards = boardsFor(current.gender ?? gender);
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

/// One tappable pill of the More page's progress card: an icon, a small
/// title and a bold line under it.
class MoreProgressPill extends StatelessWidget {
  const MoreProgressPill({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      _Pill(icon: icon, title: title, value: value, onTap: onTap);
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.worship;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      label: '$title, $value',
      excludeSemantics: true,
      child: Material(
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
                  Icon(icon, color: tone.solid, size: 32),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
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
