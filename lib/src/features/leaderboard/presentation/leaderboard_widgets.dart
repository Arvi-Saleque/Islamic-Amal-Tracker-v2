import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/app_tones.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../data/leaderboard_repository.dart';
import '../domain/leaderboard_period.dart';

/// [text] with the app language's digits.
String leaderboardDigits(AppLocalizations l10n, String text) =>
    AppNumberFormatter.localizeDigits(text, l10n.localeName);

String leaderboardBoardName(AppLocalizations l10n, LeaderboardBoard board) =>
    switch (board) {
      LeaderboardBoard.brothers => l10n.leaderboardBoardBrothers,
      LeaderboardBoard.sisters => l10n.leaderboardBoardSisters,
      LeaderboardBoard.fajr => l10n.leaderboardBoardFajr,
    };

/// A board's short name for its tab.
String leaderboardTabName(AppLocalizations l10n, LeaderboardBoard board) =>
    switch (board) {
      LeaderboardBoard.brothers => l10n.leaderboardTabBrothers,
      LeaderboardBoard.sisters => l10n.leaderboardTabSisters,
      LeaderboardBoard.fajr => l10n.leaderboardBoardFajr,
    };

IconData leaderboardBoardIcon(LeaderboardBoard board) => switch (board) {
  LeaderboardBoard.brothers => Icons.groups_rounded,
  LeaderboardBoard.sisters => Icons.groups_rounded,
  LeaderboardBoard.fajr => Icons.wb_twilight_rounded,
};

String leaderboardPeriodName(AppLocalizations l10n, LeaderboardPeriod period) =>
    switch (period) {
      LeaderboardPeriod.week => l10n.leaderboardPeriodWeek,
      LeaderboardPeriod.month => l10n.leaderboardPeriodMonth,
      LeaderboardPeriod.hijriMonth => l10n.leaderboardPeriodHijri,
      LeaderboardPeriod.allTime => l10n.leaderboardPeriodAll,
    };

/// A row's name: "আপনি" for the member, else the nickname or the code.
String leaderboardRowName(AppLocalizations l10n, LeaderboardRow row) {
  if (row.isMe) return l10n.leaderboardYou;
  final handle = row.handle?.trim();
  if (handle != null && handle.isNotEmpty) return handle;
  return l10n.leaderboardMember(row.code);
}

/// A row's score as the board counts it: points, per cent or days.
String leaderboardScoreText(
  AppLocalizations l10n,
  LeaderboardBoard board,
  double score,
) {
  final whole = score == score.roundToDouble();
  final value = whole ? score.round().toString() : score.toStringAsFixed(1);
  final text = switch (board) {
    LeaderboardBoard.brothers => l10n.leaderboardPointsValue(value),
    LeaderboardBoard.sisters => l10n.leaderboardPercentValue(value),
    LeaderboardBoard.fajr => l10n.leaderboardDaysValue(value),
  };
  return leaderboardDigits(l10n, text);
}

/// A place in a small round tag. #1 to #3 on the theme's accent, the rest
/// on its soft background.
class LeaderboardPlaceTag extends StatelessWidget {
  const LeaderboardPlaceTag({required this.place, super.key});

  final int place;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final l10n = AppLocalizations.of(context);
    final top = place >= 1 && place <= 3;
    return Container(
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: top ? tone.solid : tone.tint,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        leaderboardDigits(l10n, l10n.leaderboardPlace('$place')),
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: top ? tone.onSolid : tone.ink,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// A lifetime streak badge ("৭ দিনের ব্যাজ"), or nothing below the first.
class LeaderboardBadge extends StatelessWidget {
  const LeaderboardBadge({required this.days, this.compact = false, super.key});

  final int days;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (days <= 0) return const SizedBox.shrink();
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final label = leaderboardDigits(
      l10n,
      compact ? '$days' : l10n.leaderboardBadgeValue('$days'),
    );
    return Semantics(
      label: leaderboardDigits(l10n, l10n.leaderboardBadgeValue('$days')),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.workspace_premium_rounded,
            size: 16,
            color: tokens.secondaryAccent,
          ),
          const SizedBox(width: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// One board row: place, name (with badge), score. The member's own row sits
/// on the theme's soft accent background with an accent border.
class LeaderboardRowTile extends StatelessWidget {
  const LeaderboardRowTile({required this.row, required this.board, super.key});

  final LeaderboardRow row;
  final LeaderboardBoard board;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      key: ValueKey('leaderboard-row-${row.code}'),
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: row.isMe ? tone.tint : tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: row.isMe ? tone.solid : tokens.borderColor),
      ),
      child: Row(
        children: [
          LeaderboardPlaceTag(place: row.place),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  leaderboardRowName(l10n, row),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (row.badge > 0 || row.provisional)
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (row.badge > 0)
                        LeaderboardBadge(days: row.badge, compact: true),
                      if (row.provisional)
                        Text(
                          l10n.leaderboardProvisional,
                          style: text.labelMedium?.copyWith(
                            color: tokens.textMuted,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            leaderboardScoreText(l10n, board, row.score),
            style: text.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// The app's mosque art, faded into a card's top right corner the way the
/// More page's progress card and the page headers use it (decoration only:
/// it never takes taps and sits under the text).
class LeaderboardCoverArt extends StatelessWidget {
  const LeaderboardCoverArt({super.key, this.width = 190, this.height = 120});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Positioned(
      top: 0,
      right: 0,
      width: width,
      height: height,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Opacity(
            opacity: dark ? 0.14 : 0.5,
            child: ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Colors.transparent, Colors.black],
                stops: [0.0, 0.5],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: ShaderMask(
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black, Colors.transparent],
                  stops: [0.55, 1.0],
                ).createShader(rect),
                blendMode: BlendMode.dstIn,
                child: Image.asset(
                  'assets/images/home/cover.webp',
                  fit: BoxFit.cover,
                  alignment: const Alignment(1, -0.1),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The leaderboard pages' card: the theme's raised surface, its card
/// border (the accent when [highlighted]) and the soft light-theme shadow
/// the More page uses; the whole card takes [onTap].
class ToneCard extends StatelessWidget {
  const ToneCard({
    required this.child,
    super.key,
    this.onTap,
    this.highlighted = false,
    this.radius = 22,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool highlighted;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final shape = BorderRadius.circular(radius);
    return AnimatedContainer(
      duration: _motion(context, const Duration(milliseconds: 200)),
      decoration: BoxDecoration(
        color: tokens.elevatedCardBackground,
        borderRadius: shape,
        border: Border.all(
          color: highlighted ? tokens.tones.progress.solid : tokens.borderColor,
          width: highlighted ? 1.5 : 1,
        ),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ]),
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: Material(
          type: MaterialType.transparency,
          child: onTap == null
              ? child
              : InkWell(onTap: onTap, borderRadius: shape, child: child),
        ),
      ),
    );
  }
}

/// [normal], or no time at all when the phone asks for less motion.
Duration _motion(BuildContext context, Duration normal) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false
    ? Duration.zero
    : normal;

/// [normal], or no time when the phone asks for less motion (the pages'
/// animations use it).
Duration leaderboardMotion(BuildContext context, Duration normal) =>
    _motion(context, normal);

/// A day's circle: filled with the accent and a tick when [done], else an
/// empty ring in the card border.
class DayCircle extends StatelessWidget {
  const DayCircle({required this.done, super.key, this.size = 26});

  final bool done;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? tone.solid : null,
        border: done
            ? null
            : Border.all(color: tokens.borderStrongColor, width: 1.5),
      ),
      child: done
          ? Icon(Icons.check_rounded, size: size * 0.66, color: tone.onSolid)
          : null,
    );
  }
}
