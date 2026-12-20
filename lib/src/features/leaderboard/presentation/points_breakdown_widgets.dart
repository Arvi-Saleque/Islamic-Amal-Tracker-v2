import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/app_tones.dart';
import '../data/leaderboard_repository.dart';
import '../domain/points_breakdown.dart';
import '../domain/points_rules.dart';
import 'leaderboard_widgets.dart';
import 'points_breakdown_screen.dart';

// Every colour on this page is one of the theme's own (tokens and
// tokens.tones), so it looks right in all twelve themes.

String _n(AppLocalizations l10n, Object value) =>
    leaderboardDigits(l10n, '$value');

String _of(AppLocalizations l10n, int points, int max) =>
    leaderboardDigits(l10n, l10n.pointsOfMax('$points', '$max'));

String pointsCategoryName(AppLocalizations l10n, PointsCategory c) =>
    switch (c) {
      PointsCategory.fard => l10n.pointsCatFard,
      PointsCategory.sunnah => l10n.pointsCatSunnah,
      PointsCategory.amal => l10n.pointsCatAmal,
      PointsCategory.dhikr => l10n.pointsCatDhikr,
      PointsCategory.quran => l10n.pointsCatQuran,
      PointsCategory.target => l10n.pointsCatTarget,
    };

IconData pointsCategoryIcon(PointsCategory c) => switch (c) {
  PointsCategory.fard => Icons.mosque_rounded,
  PointsCategory.sunnah => Icons.wb_sunny_rounded,
  PointsCategory.amal => Icons.event_available_rounded,
  PointsCategory.dhikr => Icons.repeat_rounded,
  PointsCategory.quran => Icons.auto_stories_rounded,
  PointsCategory.target => Icons.volunteer_activism_rounded,
};

String _prayerName(AppLocalizations l10n, String key) => switch (key) {
  'fajr' => l10n.prayerFajr,
  'dhuhr' => l10n.prayerDhuhr,
  'asr' => l10n.prayerAsr,
  'maghrib' => l10n.prayerMaghrib,
  _ => l10n.prayerIsha,
};

String pointsMarkName(AppLocalizations l10n, PointsPrayerMark mark) =>
    switch (mark) {
      PointsPrayerMark.takbirUla => l10n.pointsMarkTakbirUla,
      PointsPrayerMark.jamaat => l10n.pointsMarkJamaat,
      PointsPrayerMark.masbuq => l10n.pointsMarkMasbuq,
      PointsPrayerMark.alone => l10n.pointsMarkAlone,
      PointsPrayerMark.awal => l10n.pointsMarkAwal,
      PointsPrayerMark.onTime => l10n.pointsMarkOnTime,
      PointsPrayerMark.lateWaqt => l10n.pointsMarkLateWaqt,
      PointsPrayerMark.jumuah => l10n.pointsMarkJumuah,
      PointsPrayerMark.dhuhrInstead => l10n.pointsMarkDhuhrInstead,
      PointsPrayerMark.kaza => l10n.pointsMarkKaza,
      PointsPrayerMark.missed => l10n.pointsMarkMissed,
      PointsPrayerMark.notMarked => l10n.pointsMarkNotMarked,
      PointsPrayerMark.markedLate => l10n.pointsMarkMarkedLate,
      PointsPrayerMark.excused => l10n.pointsMarkExcused,
    };

// ---------------------------------------------------------------------------
// Small parts
// ---------------------------------------------------------------------------

class PointsLoading extends StatelessWidget {
  const PointsLoading({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.xl),
    child: Center(
      child: CircularProgressIndicator(color: context.tokens.primaryAccent),
    ),
  );
}

/// A message with an optional button (an error never reads as 0 points).
class PointsMessage extends StatelessWidget {
  const PointsMessage({
    required this.text,
    super.key,
    this.action,
    this.onPressed,
  });

  final String text;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: tokens.textSecondary),
          ),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: onPressed, child: Text(action!)),
          ],
        ],
      ),
    );
  }
}

class PointsSectionTitle extends StatelessWidget {
  const PointsSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: context.tokens.textPrimary,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

/// A soft note on the theme's tint.
class PointsNote extends StatelessWidget {
  const PointsNote({required this.text, super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tone.tint,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon ?? Icons.info_outline_rounded,
            size: AppIconSizes.sm,
            color: tone.ink,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: tone.ink, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small rounded pill: the tint with ink, or muted for marks that bring
/// nothing.
class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.muted = false});

  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: muted ? tokens.cardBackgroundSoft : tone.tint,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: muted ? tokens.textSecondary : tone.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// আজ | সপ্তাহ | মাস | সর্বকাল in one rounded strip.
class PointsPeriodSelector extends StatelessWidget {
  const PointsPeriodSelector({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final PointsBreakdownPeriod selected;
  final ValueChanged<PointsBreakdownPeriod> onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    String name(PointsBreakdownPeriod p) => switch (p) {
      PointsBreakdownPeriod.day => l10n.pointsPeriodToday,
      PointsBreakdownPeriod.week => l10n.pointsPeriodWeek,
      PointsBreakdownPeriod.month => l10n.pointsPeriodMonth,
      PointsBreakdownPeriod.all => l10n.pointsPeriodAll,
    };
    const periods = PointsBreakdownPeriod.values;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: tokens.elevatedCardBackground,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        children: [
          for (var i = 0; i < periods.length; i++) ...[
            if (i > 0)
              Container(
                width: 1,
                height: 20,
                color: periods[i] == selected || periods[i - 1] == selected
                    ? Colors.transparent
                    : tokens.dividerColor,
              ),
            Expanded(
              child: Semantics(
                selected: periods[i] == selected,
                button: true,
                child: InkWell(
                  key: ValueKey('points-period-${periods[i].name}'),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  onTap: () => onSelected(periods[i]),
                  child: AnimatedContainer(
                    duration: leaderboardMotion(
                      context,
                      const Duration(milliseconds: 200),
                    ),
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: periods[i] == selected ? tone.solid : null,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        name(periods[i]),
                        maxLines: 1,
                        style: text.titleSmall?.copyWith(
                          color: periods[i] == selected
                              ? tone.onSolid
                              : tokens.textSecondary,
                          fontWeight: periods[i] == selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A ring with "earned/max" in the middle; it fills smoothly unless the
/// phone asks for less motion.
class PointsRing extends StatelessWidget {
  const PointsRing({
    required this.points,
    required this.max,
    super.key,
    this.size = 120,
  });

  final int? points;
  final int? max;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final l10n = AppLocalizations.of(context);
    final p = points;
    final m = max;
    final value = p == null || m == null || m <= 0 ? 0.0 : p / m;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: leaderboardMotion(context, const Duration(milliseconds: 700)),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: v,
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
              backgroundColor: tokens.progressTrack,
              valueColor: AlwaysStoppedAnimation(tone.solid),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    p == null || m == null ? '—' : _of(l10n, p, m),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The day's total: the ring, "আজকের পয়েন্ট" and the art.
class PointsDayHero extends StatelessWidget {
  const PointsDayHero({required this.day, required this.isToday, super.key});

  /// Null while the server has not counted the day yet.
  final LeaderboardDay? day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final d = day;
    final note = d == null
        ? l10n.pointsNotYet
        : !d.eligible
        ? l10n.pointsNotCounted
        : d.isFinal
        ? l10n.pointsFinalDay
        : l10n.pointsMayChange;
    final counted = d != null && d.eligible;
    return ToneCard(
      key: const ValueKey('points-day-hero'),
      child: Stack(
        children: [
          const LeaderboardCoverArt(width: 200, height: 150),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    label: counted ? _of(l10n, d.points, d.maxPoints) : note,
                    excludeSemantics: true,
                    child: PointsRing(
                      points: counted ? d.points : null,
                      max: counted ? d.maxPoints : null,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    child: VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: tokens.dividerColor,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isToday
                              ? l10n.pointsTodayPoints
                              : l10n.pointsDayPoints,
                          style: text.titleLarge?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          note,
                          style: text.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// The six parts
// ---------------------------------------------------------------------------

/// The parts in one card. With [onToggle] each row opens in place (one at
/// a time) to its [details]; without it the rows only show totals (a week,
/// a month, all time).
class PointsCategoryCard extends StatelessWidget {
  const PointsCategoryCard({
    required this.points,
    required this.max,
    super.key,
    this.open,
    this.onToggle,
    this.details,
  });

  final Map<PointsCategory, int> points;
  final Map<PointsCategory, int> max;
  final PointsCategory? open;
  final ValueChanged<PointsCategory>? onToggle;
  final Widget Function(PointsCategory category)? details;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    const categories = PointsCategory.values;
    return ToneCard(
      key: const ValueKey('points-category-card'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Column(
          children: [
            for (var i = 0; i < categories.length; i++) ...[
              if (i > 0 && open != categories[i] && open != categories[i - 1])
                Divider(
                  height: 1,
                  indent: AppSpacing.lg,
                  endIndent: AppSpacing.lg,
                  color: tokens.dividerColor,
                ),
              _CategoryRow(
                category: categories[i],
                points: points[categories[i]] ?? 0,
                max: max[categories[i]] ?? 0,
                open: open == categories[i],
                onTap: onToggle == null ? null : () => onToggle!(categories[i]),
                details: details,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.points,
    required this.max,
    required this.open,
    required this.onTap,
    required this.details,
  });

  final PointsCategory category;
  final int points;
  final int max;
  final bool open;
  final VoidCallback? onTap;
  final Widget Function(PointsCategory category)? details;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final motion = leaderboardMotion(
      context,
      const Duration(milliseconds: 220),
    );
    final header = InkWell(
      key: ValueKey('points-category-${category.part}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tone.solid,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                pointsCategoryIcon(category),
                color: tone.onSolid,
                size: AppIconSizes.lg,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pointsCategoryName(l10n, category),
                          style: text.titleSmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        _of(l10n, points, max),
                        style: text.titleSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _Bar(value: max <= 0 ? 0 : points / max),
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.xs),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: motion,
                child: Icon(
                  Icons.expand_more_rounded,
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
    final body = Semantics(
      expanded: onTap == null ? null : open,
      child: header,
    );
    if (details == null) return body;
    return AnimatedContainer(
      duration: motion,
      margin: EdgeInsets.symmetric(
        horizontal: open ? AppSpacing.sm : 0,
        vertical: open ? AppSpacing.xs : 0,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: open ? tokens.tones.progress.solid : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          body,
          AnimatedSize(
            duration: motion,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: open
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(height: 1, color: tokens.dividerColor),
                        const SizedBox(height: AppSpacing.sm),
                        details!(category),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: leaderboardMotion(context, const Duration(milliseconds: 500)),
        builder: (context, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: 7,
          backgroundColor: tokens.progressTrack,
          valueColor: AlwaysStoppedAnimation(tokens.tones.progress.solid),
        ),
      ),
    );
  }
}

/// One detail line: a name, a pill and the points on the right.
class _Line extends StatelessWidget {
  const _Line({
    required this.name,
    this.badge,
    this.badgeMuted = false,
    this.points,
    this.pointsMuted = false,
  });

  final String name;
  final String? badge;
  final bool badgeMuted;
  final String? points;
  final bool pointsMuted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              name,
              style: text.titleSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (badge != null)
            Expanded(
              flex: 5,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: _Pill(badge!, muted: badgeMuted),
              ),
            ),
          const SizedBox(width: AppSpacing.sm),
          if (points != null) _Pill(points!, muted: pointsMuted),
        ],
      ),
    );
  }
}

/// The lines behind one part of a day. Counts and names come from this
/// phone; a line shows its points only when this phone's part adds up to
/// the server's ([PointsCategoryDetails.matches]).
class PointsCategoryDetails extends StatefulWidget {
  const PointsCategoryDetails({
    required this.category,
    required this.server,
    required this.local,
    super.key,
  });

  final PointsCategory category;
  final LeaderboardDay server;
  final PointsLocalDay? local;

  bool get matches =>
      local != null && local!.pointsIn(category) == pointsIn(server, category);

  @override
  State<PointsCategoryDetails> createState() => _PointsCategoryDetailsState();
}

class _PointsCategoryDetailsState extends State<PointsCategoryDetails> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final local = widget.local;
    if (local == null) return const PointsLoading();
    final children = switch (widget.category) {
      PointsCategory.fard => _fard(context, local),
      PointsCategory.sunnah => _sunnah(context, local),
      PointsCategory.amal => _amal(context, local),
      PointsCategory.dhikr => _dhikr(context, local),
      PointsCategory.quran => _quran(context, local),
      PointsCategory.target => _target(context, local),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...children,
        if (!widget.matches) ...[
          const SizedBox(height: AppSpacing.sm),
          PointsNote(text: l10n.pointsLocalMismatch),
        ],
      ],
    );
  }

  TextStyle? _muted(BuildContext context) => Theme.of(
    context,
  ).textTheme.bodySmall?.copyWith(color: context.tokens.textSecondary);

  TextStyle? _strong(BuildContext context) =>
      Theme.of(context).textTheme.titleSmall?.copyWith(
        color: context.tokens.textPrimary,
        fontWeight: FontWeight.w800,
      );

  List<Widget> _fard(BuildContext context, PointsLocalDay local) {
    final l10n = AppLocalizations.of(context);
    final show = widget.matches;
    final lines = local.prayers;
    return [
      for (final p in lines)
        _Line(
          name: _prayerName(l10n, p.key),
          badge: pointsMarkName(l10n, p.mark),
          badgeMuted:
              p.points == null ||
              p.points == 0 ||
              p.mark == PointsPrayerMark.excused,
          points: p.mark == PointsPrayerMark.excused
              ? l10n.pointsExcluded
              : !show || p.points == null || p.points == 0
              ? '—'
              : _n(l10n, l10n.pointsPlus('${p.points}')),
          pointsMuted: !show || p.points == null || p.points == 0,
        ),
      if (lines.any((p) => p.mark == PointsPrayerMark.markedLate)) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.pointsMarkedLateNote, style: _muted(context)),
      ],
      if (lines.any((p) => p.mark == PointsPrayerMark.excused)) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.pointsExcusedNote, style: _muted(context)),
      ],
    ];
  }

  List<Widget> _sunnah(BuildContext context, PointsLocalDay local) {
    final l10n = AppLocalizations.of(context);
    final lines = local.prayers.where(
      (p) => p.sunnahTotal > 0 || p.witr != null,
    );
    if (local.sunnahTotal == 0) {
      return [Text(l10n.pointsSunnahNone, style: _muted(context))];
    }
    return [
      for (final p in lines) ...[
        if (p.sunnahTotal > 0)
          _Line(
            name: _prayerName(l10n, p.key),
            badge: _of(l10n, p.sunnahDone, p.sunnahTotal),
            badgeMuted: p.sunnahDone == 0,
          ),
        if (p.witr != null)
          _Line(
            name: l10n.pointsWitr,
            badge: p.witr! ? '✓' : '—',
            badgeMuted: !p.witr!,
          ),
      ],
      const SizedBox(height: AppSpacing.sm),
      Text(
        leaderboardDigits(
          l10n,
          l10n.pointsSunnahSummary(
            '${local.sunnahDone}',
            '${local.sunnahTotal}',
          ),
        ),
        style: _strong(context),
      ),
      Text(l10n.pointsSunnahBasis, style: _muted(context)),
    ];
  }

  List<Widget> _amal(BuildContext context, PointsLocalDay local) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    if (local.amal.isEmpty) {
      return [Text(l10n.pointsAmalNone, style: _muted(context))];
    }
    final sorted = [...local.amal]
      ..sort((a, b) {
        int rank(PointsAmalLine x) => x.done && x.counts
            ? 0
            : x.counts
            ? 1
            : 2;
        return rank(a).compareTo(rank(b));
      });
    const shown = 6;
    final visible = _all ? sorted : sorted.take(shown).toList();
    final counted = local.countedAmal;
    final perItem = widget.matches && counted <= PointsRules.amalMax;
    return [
      Text(
        leaderboardDigits(
          l10n,
          '${l10n.pointsAmalSummary('$counted')} · '
          '${l10n.pointsOfMax('${pointsIn(widget.server, PointsCategory.amal)}', '${PointsRules.amalMax}')}',
        ),
        style: _strong(context),
      ),
      const SizedBox(height: AppSpacing.xs),
      for (final a in visible)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Icon(
                a.done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: AppIconSizes.md,
                color: a.done ? tokens.tones.progress.solid : tokens.textMuted,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  a.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
                ),
              ),
              if (!a.counts)
                Text(l10n.pointsAmalNotOnBoard, style: _muted(context))
              else if (a.done && perItem)
                _Pill(_n(l10n, l10n.pointsPlus('${PointsRules.amalPerItem}'))),
            ],
          ),
        ),
      if (sorted.length > shown)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => setState(() => _all = !_all),
            child: Text(
              _all
                  ? l10n.pointsSeeLess
                  : leaderboardDigits(
                      l10n,
                      l10n.pointsSeeAll('${sorted.length}'),
                    ),
            ),
          ),
        ),
      if (counted >= PointsRules.amalMax) ...[
        const SizedBox(height: AppSpacing.xs),
        PointsNote(
          text: l10n.pointsAmalCap,
          icon: Icons.favorite_border_rounded,
        ),
      ],
    ];
  }

  List<Widget> _dhikr(BuildContext context, PointsLocalDay local) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final tier = pointsDhikrTier(local.dhikrTotal);
    return [
      Text(
        leaderboardDigits(l10n, l10n.pointsDhikrTotal('${local.dhikrTotal}')),
        style: _strong(context),
      ),
      const SizedBox(height: AppSpacing.sm),
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final (count, points) in PointsRules.dhikrTiers)
            Semantics(
              label: leaderboardDigits(l10n, '$count → $points'),
              excludeSemantics: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: local.dhikrTotal >= count ? tone.solid : null,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: local.dhikrTotal >= count
                        ? tone.solid
                        : tokens.borderStrongColor,
                  ),
                ),
                child: Text(
                  _n(l10n, count),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: local.dhikrTotal >= count
                        ? tone.onSolid
                        : tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(
        tier.nextCount == null
            ? l10n.pointsDhikrTop
            : leaderboardDigits(
                l10n,
                l10n.pointsDhikrNext(
                  '${tier.nextCount! - local.dhikrTotal}',
                  '${tier.nextPoints}',
                ),
              ),
        style: _muted(context),
      ),
      Text(l10n.leaderboardRuleDhikrBody, style: _muted(context)),
    ];
  }

  String _unit(AppLocalizations l10n, String unit, double value) {
    final v = value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(1);
    return leaderboardDigits(l10n, switch (unit) {
      'minutes' => l10n.pointsUnitMinutes(v),
      'pages' => l10n.pointsUnitPages(v),
      'ayah' => l10n.pointsUnitAyah(v),
      'surah' => l10n.pointsUnitSurah(v),
      'juz' => l10n.pointsUnitJuz(v),
      _ => v,
    });
  }

  List<Widget> _quran(BuildContext context, PointsLocalDay local) {
    final l10n = AppLocalizations.of(context);
    return [
      if (local.quran.isEmpty)
        Text(l10n.pointsQuranNone, style: _muted(context))
      else
        for (final q in local.quran)
          _Line(name: q.title, badge: _unit(l10n, q.unit, q.value)),
      const SizedBox(height: AppSpacing.sm),
      Text(l10n.leaderboardRuleQuranBody, style: _muted(context)),
    ];
  }

  List<Widget> _target(BuildContext context, PointsLocalDay local) {
    final l10n = AppLocalizations.of(context);
    final total = local.istighfar + local.durood;
    const need = PointsRules.targetCount;
    return [
      _Line(
        name: l10n.pointsIstighfar,
        points: leaderboardDigits(l10n, l10n.pointsTimes('${local.istighfar}')),
        pointsMuted: true,
      ),
      _Line(
        name: l10n.pointsDurood,
        points: leaderboardDigits(l10n, l10n.pointsTimes('${local.durood}')),
        pointsMuted: true,
      ),
      _Line(name: l10n.pointsTotal, points: _of(l10n, total, need)),
      const SizedBox(height: AppSpacing.xs),
      _Bar(value: total / need),
      const SizedBox(height: AppSpacing.sm),
      Text(
        leaderboardDigits(
          l10n,
          total >= need
              ? l10n.pointsTargetEarned('${PointsRules.targetBonus}')
              : l10n.pointsTargetLeft(
                  '${need - total}',
                  '${PointsRules.targetBonus}',
                ),
        ),
        style: _strong(context),
      ),
    ];
  }
}

// ---------------------------------------------------------------------------
// The week's run bonus
// ---------------------------------------------------------------------------

class PointsWeekBonusCard extends StatefulWidget {
  const PointsWeekBonusCard({required this.bonus, super.key});

  final PointsWeekBonus bonus;

  @override
  State<PointsWeekBonusCard> createState() => _PointsWeekBonusCardState();
}

class _PointsWeekBonusCardState extends State<PointsWeekBonusCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final bonus = widget.bonus;
    final motion = leaderboardMotion(
      context,
      const Duration(milliseconds: 220),
    );
    return ToneCard(
      key: const ValueKey('points-week-bonus'),
      highlighted: _open,
      child: Column(
        children: [
          Semantics(
            expanded: _open,
            child: InkWell(
              key: const ValueKey('points-week-bonus-toggle'),
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Icon(
                      Icons.card_giftcard_rounded,
                      color: tokens.tones.progress.solid,
                      size: AppIconSizes.lg,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.pointsWeekBonus,
                        style: text.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      _of(l10n, bonus.earned, PointsWeekBonus.available),
                      style: text.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: motion,
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: motion,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(height: 1, color: tokens.dividerColor),
                        const SizedBox(height: AppSpacing.md),
                        _BonusLine(
                          title: l10n.pointsBonusFull,
                          run: bonus.fullRun,
                          earned: bonus.fullEarned,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _BonusLine(
                          title: l10n.pointsBonusPerfect,
                          run: bonus.perfectRun,
                          earned: bonus.perfectEarned,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          leaderboardDigits(
                            l10n,
                            l10n.pointsBonusHint(
                              '${PointsRules.weekStreakDays}',
                            ),
                          ),
                          style: text.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BonusLine extends StatelessWidget {
  const _BonusLine({
    required this.title,
    required this.run,
    required this.earned,
  });

  final String title;
  final int run;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    const need = PointsRules.weekStreakDays;
    final shown = math.min(run, need);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: text.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            _Pill(
              earned
                  ? _n(l10n, l10n.pointsPlus('${PointsRules.weekStreakBonus}'))
                  : l10n.pointsBonusPending,
              muted: !earned,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          label: leaderboardDigits(
            l10n,
            '${l10n.leaderboardDaysOf('$shown', '$need')}, '
            '${earned ? l10n.pointsBonusEarned : l10n.pointsBonusPending}',
          ),
          excludeSemantics: true,
          child: Row(
            children: [
              for (var i = 0; i < need; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.xs),
                DayCircle(done: i < shown, size: 24),
              ],
              const SizedBox(width: AppSpacing.md),
              Flexible(
                child: Text(
                  leaderboardDigits(
                    l10n,
                    l10n.leaderboardDaysOf('$shown', '$need'),
                  ),
                  style: text.bodySmall?.copyWith(color: tokens.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// A period's totals, bars and days
// ---------------------------------------------------------------------------

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall?.copyWith(color: tokens.textMuted)),
        const SizedBox(height: 2),
        Text(
          value,
          style: text.titleLarge?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
    return onTap == null
        ? content
        : InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: content,
          );
  }
}

/// A period's figures two to a row: daily points, the weeks' bonus, the
/// total (what the brothers' board counts) and, when asked, the average,
/// the best day and the best week.
class PointsTotalsCard extends StatelessWidget {
  const PointsTotalsCard({
    required this.totals,
    super.key,
    this.note,
    this.showAverage = false,
    this.showBestWeek = false,
    this.onOpenDay,
  });

  final PointsPeriodTotals totals;
  final String? note;
  final bool showAverage;
  final bool showBestWeek;
  final ValueChanged<DateTime>? onOpenDay;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    if (totals.days.isEmpty) {
      return ToneCard(child: PointsMessage(text: l10n.pointsPeriodEmpty));
    }
    final best = totals.bestDay;
    final figures = <Widget>[
      _Figure(label: l10n.pointsTotalPoints, value: _n(l10n, totals.total)),
      _Figure(
        label: l10n.pointsDailyPoints,
        value: _of(l10n, totals.points, totals.maxPoints),
      ),
      _Figure(label: l10n.pointsWeekBonus, value: _n(l10n, totals.bonus)),
      _Figure(
        label: l10n.pointsCountedDays,
        value: _n(l10n, totals.countedDays),
      ),
      if (showAverage)
        _Figure(
          label: l10n.pointsAverage,
          value: _n(l10n, totals.average.toStringAsFixed(1)),
        ),
      if (showAverage && best != null)
        _Figure(
          label: l10n.pointsBestDay,
          value: _of(l10n, best.points, best.maxPoints),
          onTap: onOpenDay == null ? null : () => onOpenDay!(best.day),
        ),
      if (showBestWeek && totals.bestWeek != null)
        _Figure(label: l10n.pointsBestWeek, value: _n(l10n, totals.bestWeek!)),
    ];
    return ToneCard(
      key: const ValueKey('points-totals'),
      child: Stack(
        children: [
          const LeaderboardCoverArt(width: 170, height: 110),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = (constraints.maxWidth - AppSpacing.md) / 2;
                    return Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: [
                        for (final f in figures)
                          SizedBox(width: width, child: f),
                      ],
                    );
                  },
                ),
                if (note != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Divider(height: 1, color: tokens.dividerColor),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    note!,
                    style: text.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One bar a day: the day's points against its maximum. Today is marked,
/// a day still to come and a day without a count stay empty, an excused
/// day shows its own word; a tap shows the day's score and a way to open
/// it.
class PointsBarChart extends StatefulWidget {
  const PointsBarChart({
    required this.days,
    required this.data,
    required this.today,
    required this.weekdayLabels,
    required this.onOpenDay,
    super.key,
  });

  final List<DateTime> days;
  final List<LeaderboardDay> data;
  final DateTime today;
  final bool weekdayLabels;
  final ValueChanged<DateTime> onOpenDay;

  @override
  State<PointsBarChart> createState() => _PointsBarChartState();
}

class _PointsBarChartState extends State<PointsBarChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final locale = l10n.localeName;
    final byDay = {
      for (final d in widget.data)
        DateTime(d.day.year, d.day.month, d.day.day): d,
    };
    final many = widget.days.length > 7;

    String scoreOf(DateTime day) {
      final d = byDay[day];
      if (day.isAfter(widget.today)) return l10n.pointsFutureDay;
      if (d == null) return l10n.pointsNoData;
      if (!d.eligible) return l10n.pointsMarkExcused;
      return _of(l10n, d.points, d.maxPoints);
    }

    final selected = _selected == null || _selected! >= widget.days.length
        ? null
        : widget.days[_selected!];

    return ToneCard(
      key: const ValueKey('points-bar-chart'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 140,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < widget.days.length; i++)
                    Expanded(
                      child: _BarColumn(
                        key: ValueKey(
                          'points-bar-${widget.days[i].year}-'
                          '${widget.days[i].month}-${widget.days[i].day}',
                        ),
                        day: widget.days[i],
                        data: byDay[widget.days[i]],
                        future: widget.days[i].isAfter(widget.today),
                        today: widget.days[i] == widget.today,
                        selected: _selected == i,
                        thin: many,
                        label: widget.weekdayLabels
                            ? intl.DateFormat(
                                'E',
                                locale,
                              ).format(widget.days[i])
                            : (widget.days[i].day == 1 ||
                                  widget.days[i].day % 7 == 1)
                            ? _n(l10n, widget.days[i].day)
                            : '',
                        semantics:
                            '${leaderboardDigits(l10n, intl.DateFormat('EEEE, d MMMM', locale).format(widget.days[i]))}: '
                            '${scoreOf(widget.days[i])}',
                        onTap: () => setState(
                          () => _selected = _selected == i ? null : i,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (selected != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Divider(height: 1, color: tokens.dividerColor),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                children: [
                  Text(
                    leaderboardDigits(
                      l10n,
                      l10n.pointsSelectedDay(
                        intl.DateFormat(
                          'EEEE, d MMMM',
                          locale,
                        ).format(selected),
                        scoreOf(selected),
                      ),
                    ),
                    style: text.bodyMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (!selected.isAfter(widget.today))
                    TextButton(
                      key: const ValueKey('points-bar-open-day'),
                      onPressed: () => widget.onOpenDay(selected),
                      style: TextButton.styleFrom(foregroundColor: tone.solid),
                      child: Text(l10n.pointsOpenDay),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BarColumn extends StatelessWidget {
  const _BarColumn({
    required this.day,
    required this.data,
    required this.future,
    required this.today,
    required this.selected,
    required this.thin,
    required this.label,
    required this.semantics,
    required this.onTap,
    super.key,
  });

  final DateTime day;
  final LeaderboardDay? data;
  final bool future;
  final bool today;
  final bool selected;
  final bool thin;
  final String label;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final text = Theme.of(context).textTheme;
    final d = data;
    final excused = d != null && !d.eligible;
    final value = d == null || !d.eligible || d.maxPoints <= 0
        ? 0.0
        : (d.points / d.maxPoints).clamp(0.0, 1.0);
    return Semantics(
      button: true,
      selected: selected,
      label: semantics,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: thin ? 1 : 4),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = math.min(
                      constraints.maxWidth,
                      thin ? 10.0 : 26.0,
                    );
                    return Center(
                      child: Container(
                        width: width,
                        decoration: BoxDecoration(
                          // Still to come or not counted: an empty
                          // outline; excused: the soft card colour; a
                          // counted day: the track with its fill.
                          color: future || d == null
                              ? null
                              : excused
                              ? tokens.cardBackgroundSoft
                              : tokens.progressTrack,
                          borderRadius: BorderRadius.circular(width / 2),
                          border: future || d == null || today || selected
                              ? Border.all(
                                  color: selected || today
                                      ? tone.solid
                                      : future
                                      ? tokens.dividerColor
                                      : tokens.borderStrongColor,
                                  width: selected ? 2 : 1,
                                )
                              : null,
                        ),
                        alignment: Alignment.bottomCenter,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: value),
                          duration: leaderboardMotion(
                            context,
                            const Duration(milliseconds: 600),
                          ),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, _) => FractionallySizedBox(
                            heightFactor: v,
                            widthFactor: 1,
                            child: v <= 0
                                ? null
                                : DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: tone.solid,
                                      borderRadius: BorderRadius.circular(
                                        width / 2,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              SizedBox(
                height: 20,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: text.labelSmall?.copyWith(
                      color: today ? tone.solid : tokens.textSecondary,
                      fontWeight: today ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A day of a week: the date and the score; it opens to the six parts and
/// a way to open the day.
class PointsDayTile extends StatefulWidget {
  const PointsDayTile({required this.day, required this.onOpenDay, super.key});

  final LeaderboardDay day;
  final ValueChanged<DateTime> onOpenDay;

  @override
  State<PointsDayTile> createState() => _PointsDayTileState();
}

class _PointsDayTileState extends State<PointsDayTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final day = widget.day;
    final motion = leaderboardMotion(
      context,
      const Duration(milliseconds: 220),
    );
    return ToneCard(
      highlighted: _open,
      radius: AppRadius.xl,
      child: Column(
        children: [
          Semantics(
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        leaderboardDigits(
                          l10n,
                          intl.DateFormat(
                            'EEEE, d MMM',
                            l10n.localeName,
                          ).format(day.day),
                        ),
                        style: text.titleSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      day.eligible
                          ? _of(l10n, day.points, day.maxPoints)
                          : l10n.leaderboardDayNotCounted,
                      style: text.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: motion,
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: motion,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (day.eligible)
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              for (final c in PointsCategory.values)
                                _Pill(
                                  '${pointsCategoryName(l10n, c)} '
                                  '${_of(l10n, pointsIn(day, c), pointsMaxIn(day, c))}',
                                  muted: pointsIn(day, c) == 0,
                                ),
                            ],
                          )
                        else
                          Text(
                            l10n.pointsNotCounted,
                            style: text.bodySmall?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: () => widget.onOpenDay(day.day),
                            child: Text(l10n.pointsOpenDay),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Streak and badges
// ---------------------------------------------------------------------------

class PointsStreakCard extends StatelessWidget {
  const PointsStreakCard({
    required this.currentStreak,
    required this.bestStreak,
    required this.badge,
    super.key,
  });

  final int currentStreak;
  final int bestStreak;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tone = tokens.tones.progress;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final next = PointsRules.nextBadgeAfter(bestStreak);
    return ToneCard(
      key: const ValueKey('points-streak'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  color: tokens.secondaryAccent,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    leaderboardDigits(
                      l10n,
                      l10n.leaderboardStreakNow('$currentStreak'),
                    ),
                    style: text.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              leaderboardDigits(
                l10n,
                l10n.leaderboardBestStreak('$bestStreak'),
              ),
              style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final days in PointsRules.badgeDays)
                  Semantics(
                    label: leaderboardDigits(
                      l10n,
                      l10n.leaderboardBadgeValue('$days'),
                    ),
                    excludeSemantics: true,
                    child: Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: days <= badge ? tone.solid : null,
                        border: Border.all(
                          color: days <= badge
                              ? tone.solid
                              : tokens.borderStrongColor,
                          width: 1.5,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _n(l10n, days),
                            style: text.labelLarge?.copyWith(
                              color: days <= badge
                                  ? tone.onSolid
                                  : tokens.textSecondary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (next == null)
              Text(
                l10n.pointsAllBadges,
                style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
              )
            else ...[
              Text(
                leaderboardDigits(
                  l10n,
                  l10n.pointsStreakToNext(
                    '${math.min(currentStreak, next)}',
                    '$next',
                  ),
                ),
                style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xs),
              _Bar(value: currentStreak / next),
            ],
          ],
        ),
      ),
    );
  }
}
