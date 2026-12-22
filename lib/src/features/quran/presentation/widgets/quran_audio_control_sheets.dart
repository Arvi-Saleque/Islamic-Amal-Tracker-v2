import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_audio_player.dart';
import '../../domain/quran_audio_playback.dart';
import '../quran_audio_ui_common.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';

/// Audio UI batch 3 (docs/notes/quran-audio-ui.md): the sheets for repeat
/// and pause (Scene 06), speed (08) and the sleep timer (09, 10), and the
/// practice panel shown in a pause (07). All of them drive the one shared
/// player; none keeps a timer of its own that playback depends on.

Future<T?> _sheet<T>(BuildContext context, WidgetBuilder builder) =>
    showAppBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: context.tokens.pageBackground,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              context.tokens.pagePadding,
              AppSpacing.md,
              context.tokens.pagePadding,
              AppSpacing.lg,
            ),
            child: builder(context),
          ),
        ),
      ),
    );

String _plays(BuildContext context, int n) =>
    n == 0 ? AppLocalizations.of(context).quranRepeatForever : context.qn(n);

/// Title row: icon | title and the range | ✕.
class _SheetHead extends StatelessWidget {
  const _SheetHead({
    required this.icon,
    required this.title,
    this.subtitle,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: Icon(icon, size: 30, color: tokens.quranInk),
        ),
        Container(
          width: 1,
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          color: tokens.borderColor,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle case final s?)
                Text(
                  s,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        IconButton(
          key: const Key('sheet-close'),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.close_rounded, color: tokens.textPrimary),
        ),
      ],
    );
  }
}

String? _rangeLine(BuildContext context, QuranAudioState s) {
  final range = s.plan?.range;
  if (range == null) return null;
  return range.isOneSurah
      ? '${context.surahName(range.start.surah)} · ${quranAyahsLabel(context, range)}'
      : context.rangeLabel(range);
}

/// One choice in a row of choices: filled with the accent when picked.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
    this.semanticLabel,
    this.big = false,
    super.key,
  });

  final String label;
  final String? semanticLabel;
  final bool selected;
  final bool big;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final enabled = onTap != null;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Material(
        color: selected ? tokens.quranAccent : tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? tokens.quranAccent : tokens.borderColor,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: big ? 56 : 48),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style:
                      (big
                              ? theme.textTheme.titleLarge
                              : theme.textTheme.titleMedium)
                          ?.copyWith(
                            color: selected
                                ? tokens.quranOnAccent
                                : enabled
                                ? tokens.textPrimary
                                : tokens.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Choices in a grid that wraps to a second line on a narrow phone.
class _ChoiceGrid extends StatelessWidget {
  const _ChoiceGrid({required this.children, this.perRow = 6, super.key});

  final List<Widget> children;
  final int perRow;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      // Fewer per row when the text is large or the phone is narrow.
      var n = perRow;
      while (n > 3 && c.maxWidth / n < 52 * scale) {
        n = (n / 2).ceil();
      }
      const gap = AppSpacing.sm;
      final w = (c.maxWidth - gap * (n - 1)) / n;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: w, child: child),
        ],
      );
    },
  );
}

Widget _question(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
  child: Text(
    text,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(
      color: context.tokens.textPrimary,
      fontWeight: FontWeight.w700,
    ),
  ),
);

Widget _note(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.only(top: AppSpacing.sm),
  child: Text(
    text,
    style: Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: context.tokens.textSecondary),
  ),
);

ButtonStyle _primary(BuildContext context) => FilledButton.styleFrom(
  backgroundColor: context.tokens.quranAccent,
  foregroundColor: context.tokens.quranOnAccent,
  disabledBackgroundColor: context.tokens.progressTrack,
  disabledForegroundColor: context.tokens.textMuted,
  minimumSize: const Size.fromHeight(54),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
);

// ---------------------------------------------------------------------------
// Scene 06: repeat and pause.

Future<void> showQuranRepeatSheet(
  BuildContext context, {
  required QuranAudioController controller,
}) => _sheet<void>(context, (_) => QuranRepeatSheet(controller: controller));

/// Total plays per ayah and for the range (1, 2, 3, 5, 10, ∞) and the pause
/// after each recitation. A draft: "প্রয়োগ করুন" gives it to the player
/// (from the next recitation, the range is not started again); closing
/// drops it.
class QuranRepeatSheet extends StatefulWidget {
  const QuranRepeatSheet({required this.controller, super.key});

  final QuranAudioController controller;

  @override
  State<QuranRepeatSheet> createState() => _QuranRepeatSheetState();
}

class _QuranRepeatSheetState extends State<QuranRepeatSheet> {
  late QuranPlaybackOptions _draft = widget.controller.value.options;

  /// Changes the draft as it is at the tap (two quick taps both count).
  void _set(QuranPlaybackOptions Function(QuranPlaybackOptions d) change) =>
      setState(() => _draft = change(_draft));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final state = widget.controller.value;
    final o = _draft;
    final ayahs = state.plan?.ayahCount ?? 0;
    final gaps = [
      QuranGapMode.off,
      QuranGapMode.s2,
      QuranGapMode.s3,
      QuranGapMode.s5,
      QuranGapMode.s10,
    ];
    final finite = !o.ayahForever && !o.rangeForever;
    String times(int n) =>
        n == 0 ? l10n.quranRepeatForever : l10n.quranRepeatTimes(context.qn(n));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SheetHead(
          icon: Icons.repeat_rounded,
          title: l10n.quranRepeatTitle,
          subtitle: _rangeLine(context, state),
        ),
        _question(context, l10n.quranRepeatAyahQuestion),
        _ChoiceGrid(
          children: [
            for (final n in quranRepeatChoices)
              _Choice(
                key: Key('repeat-ayah-$n'),
                label: n == 0 ? '∞' : context.qn(n),
                semanticLabel: times(n),
                selected: o.ayahPlays == n,
                // ∞ per ayah: the range can't repeat (Next moves on).
                onTap: () => _set(
                  (d) =>
                      d.copyWith(ayahPlays: n, rangePlays: n == 0 ? 1 : null),
                ),
              ),
          ],
        ),
        if (o.ayahForever) _note(context, l10n.quranRepeatAyahForeverHint),
        _question(context, l10n.quranRepeatRangeQuestion),
        _ChoiceGrid(
          children: [
            for (final n in quranRepeatChoices)
              _Choice(
                key: Key('repeat-range-$n'),
                label: n == 0 ? '∞' : context.qn(n),
                semanticLabel: times(n),
                selected: o.rangePlays == n,
                onTap: o.ayahForever
                    ? null
                    : () => _set((d) => d.copyWith(rangePlays: n)),
              ),
          ],
        ),
        if (o.rangeForever) _note(context, l10n.quranRepeatRangeForeverHint),
        Divider(height: AppSpacing.xl, color: tokens.dividerColor),
        Text(
          l10n.quranRepeatGapQuestion,
          style: theme.textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _ChoiceGrid(
          perRow: 5,
          children: [
            for (final g in gaps)
              _Choice(
                key: Key('repeat-gap-${g.name}'),
                label: g == QuranGapMode.off
                    ? l10n.quranRepeatGapOff
                    : l10n.quranRepeatGapSeconds(
                        context.qn(g.fixed!.inSeconds),
                      ),
                selected: o.gap == g,
                onTap: () => _set((d) => d.copyWith(gap: g)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _AdaptiveCard(
          selected: o.gap == QuranGapMode.adaptive,
          onTap: () => _set((d) => d.copyWith(gap: QuranGapMode.adaptive)),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Icon(Icons.repeat_rounded, color: tokens.quranInk),
            Container(
              width: 1,
              height: 26,
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              color: tokens.borderColor,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.quranRepeatSummary(
                      times(o.ayahPlays),
                      times(o.rangePlays),
                    ),
                    key: const Key('repeat-summary'),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: tokens.textPrimary,
                    ),
                  ),
                  if (finite && ayahs > 0)
                    Text(
                      l10n.quranRepeatTotal(
                        context.qn(ayahs),
                        context.qn(o.ayahPlays),
                        context.qn(o.rangePlays),
                        context.qn(ayahs * o.ayahPlays * o.rangePlays),
                      ),
                      key: const Key('repeat-total'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            TextButton(
              key: const Key('repeat-reset'),
              onPressed: () =>
                  _set((d) => QuranPlaybackOptions(speed: d.speed)),
              child: Text(
                l10n.quranRepeatReset,
                style: TextStyle(color: tokens.quranInk),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                key: const Key('repeat-apply'),
                style: _primary(context),
                onPressed: () {
                  // Speed may have changed meanwhile from another place.
                  unawaited(
                    widget.controller.setOptions(
                      _draft.copyWith(
                        speed: widget.controller.value.options.speed,
                      ),
                    ),
                  );
                  Navigator.of(context).pop();
                },
                child: Text(
                  l10n.quranRepeatApply,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.quranOnAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AdaptiveCard extends StatelessWidget {
  const _AdaptiveCard({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        key: const Key('repeat-gap-adaptive'),
        color: selected ? tokens.quranSoft : tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected
                ? tokens.quranAccent.withValues(alpha: 0.6)
                : tokens.borderColor,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.check_circle_outline_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? tokens.quranInk : tokens.textMuted,
                ),
                Container(
                  width: 1,
                  height: 32,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  color: tokens.borderColor,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.quranRepeatGapAdaptive,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l10n.quranRepeatGapAdaptiveHint,
                        style: theme.textTheme.bodySmall?.copyWith(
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
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Scene 07: practice during a pause.

/// In a pause between recitations, in place of the seek bar and the
/// controls: the countdown, "এবার আপনি পড়ুন", what plays next, and
/// pause / skip. The countdown is the player's own (`gapLeft`).
class QuranPracticePanel extends StatelessWidget {
  const QuranPracticePanel({
    required this.controller,
    required this.state,
    super.key,
  });

  final QuranAudioController controller;
  final QuranAudioState state;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final left = state.gapLeft ?? Duration.zero;
    final total = state.gapTotal ?? left;
    final fraction = total.inMilliseconds == 0
        ? 0.0
        : (left.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    final seconds = (left.inMilliseconds / 1000).ceil();
    final paused = state.status == QuranAudioStatus.paused;
    final plan = state.plan!;
    final nextClip = state.gapNextClip;
    final nextPlay = state.gapNextPlay;
    String? next;
    if (nextClip != null && nextPlay != null && nextClip < plan.clips.length) {
      next = l10n.quranPracticeNext(
        context.qn(plan.clips[nextClip].ref.ayah),
        quranOrdinal(context, nextPlay),
      );
    }
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.tokens.pagePadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            key: const Key('practice-panel'),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: tokens.quranSoft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tokens.borderColor),
            ),
            child: Row(
              children: [
                Semantics(
                  label: l10n.quranPracticeSecondsLeft(context.qn(seconds)),
                  excludeSemantics: true,
                  child: SizedBox.square(
                    dimension: 88,
                    child: CustomPaint(
                      painter: QuranRingPainter(
                        fraction: fraction,
                        color: tokens.quranAccent,
                        track: tokens.progressTrack,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.qn(seconds),
                              key: const Key('practice-seconds'),
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w800,
                                height: 1.0,
                              ),
                            ),
                            Text(
                              l10n.quranPracticeSeconds,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 56,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  color: tokens.borderColor,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.quranPracticeYourTurn,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (next != null)
                        Text(
                          next,
                          key: const Key('practice-next'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('practice-pause'),
                  onPressed: () => unawaited(controller.playPause()),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.textPrimary,
                    side: BorderSide(color: tokens.quranAccent),
                    minimumSize: const Size.fromHeight(50),
                    shape: const StadiumBorder(),
                  ),
                  icon: Icon(
                    paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    color: tokens.quranInk,
                  ),
                  label: Text(
                    paused ? l10n.quranPracticeResume : l10n.quranPracticePause,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('practice-skip'),
                  onPressed: () => unawaited(controller.skipGap()),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.quranAccent,
                    foregroundColor: tokens.quranOnAccent,
                    minimumSize: const Size.fromHeight(50),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.fast_forward_rounded),
                  label: Text(l10n.quranPracticeSkip),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "শুনেছেন ২/৩ বার" and "রেঞ্জ ১/২" while repeats are on.
class QuranRepeatProgress extends StatelessWidget {
  const QuranRepeatProgress({required this.state, super.key});

  final QuranAudioState state;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final o = state.options;
    Widget pill(IconData icon, String text, Key key) => Expanded(
      child: Container(
        key: key,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: tokens.quranSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.borderColor),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: tokens.quranInk),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.sm,
        tokens.pagePadding,
        0,
      ),
      child: Row(
        children: [
          if (o.ayahPlays != 1)
            pill(
              Icons.hearing_rounded,
              l10n.quranPracticeHeard(
                context.qn(state.ayahPlay),
                _plays(context, o.ayahPlays),
              ),
              const Key('practice-heard'),
            ),
          if (o.ayahPlays != 1 && o.rangePlays != 1)
            const SizedBox(width: AppSpacing.sm),
          if (o.rangePlays != 1)
            pill(
              Icons.repeat_rounded,
              l10n.quranPracticeRange(
                context.qn(state.rangeCycle),
                _plays(context, o.rangePlays),
              ),
              const Key('practice-range'),
            ),
        ],
      ),
    );
  }
}

/// A ring that empties as [fraction] goes from 1 to 0.
class QuranRingPainter extends CustomPainter {
  QuranRingPainter({
    required this.fraction,
    required this.color,
    required this.track,
    this.width = 7,
  });

  final double fraction;
  final Color color;
  final Color track;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final ring = rect.deflate(width / 2);
    canvas.drawArc(
      ring,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
    canvas.drawArc(
      ring,
      -math.pi / 2,
      math.pi * 2 * fraction,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width,
    );
  }

  @override
  bool shouldRepaint(QuranRingPainter old) =>
      old.fraction != fraction || old.color != color || old.track != track;
}

// ---------------------------------------------------------------------------
// Scene 08: speed.

Future<void> showQuranSpeedSheet(
  BuildContext context, {
  required QuranAudioController controller,
}) => _sheet<void>(context, (_) => QuranSpeedSheet(controller: controller));

String quranSpeedText(BuildContext context, double speed) {
  final t = speed == speed.roundToDouble()
      ? speed.toStringAsFixed(0)
      : speed.toString();
  return AppLocalizations.of(context).quranPlayerSpeedValue(context.qn(t));
}

String _speedHint(AppLocalizations l10n, double s) => switch (s) {
  0.75 => l10n.quranSpeed075,
  0.85 => l10n.quranSpeed085,
  1.15 => l10n.quranSpeed115,
  1.25 => l10n.quranSpeed125,
  1.5 => l10n.quranSpeed150,
  _ => l10n.quranSpeed100,
};

/// Six speeds; a tap changes the speed at once, the sheet stays open and
/// the ayah goes on from where it is (paused stays paused).
class QuranSpeedSheet extends StatelessWidget {
  const QuranSpeedSheet({required this.controller, super.key});

  final QuranAudioController controller;

  void _set(double speed) {
    final o = controller.value.options;
    if (o.speed == speed) return;
    unawaited(controller.setOptions(o.copyWith(speed: speed)));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<QuranAudioState>(
      valueListenable: controller,
      builder: (context, state, _) {
        final speed = state.options.speed;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetHead(icon: Icons.speed_rounded, title: l10n.quranSpeedTitle),
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Text(
                quranSpeedText(context, speed),
                key: const Key('speed-current'),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: tokens.quranInk,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Center(
              child: Text(
                _speedHint(l10n, speed),
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _ChoiceGrid(
              perRow: 3,
              children: [
                for (final s in quranSpeedChoices)
                  _Choice(
                    key: Key('speed-$s'),
                    big: true,
                    label: quranSpeedText(context, s),
                    semanticLabel:
                        '${quranSpeedText(context, s)}, ${_speedHint(l10n, s)}',
                    selected: speed == s,
                    onTap: () => _set(s),
                  ),
              ],
            ),
            _note(context, l10n.quranSpeedPitch),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              key: const Key('speed-reset'),
              onPressed: speed == 1 ? null : () => _set(1),
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.textPrimary,
                side: BorderSide(color: tokens.borderColor),
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(l10n.quranSpeedReset),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Scenes 09 and 10: sleep timer.

/// Opens the running timer (Scene 10) when one is set, else its setup (09).
Future<void> showQuranSleepSheet(
  BuildContext context, {
  required QuranAudioController controller,
}) => _sheet<void>(context, (_) => QuranSleepSheet(controller: controller));

class QuranSleepSheet extends StatefulWidget {
  const QuranSleepSheet({required this.controller, super.key});

  final QuranAudioController controller;

  @override
  State<QuranSleepSheet> createState() => _QuranSleepSheetState();
}

class _QuranSleepSheetState extends State<QuranSleepSheet> {
  /// "সময় পরিবর্তন করুন" on the running timer shows the setup.
  bool _changing = false;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<QuranAudioState>(
    valueListenable: widget.controller,
    builder: (context, state, _) => state.sleep == null || _changing
        ? _SleepSetup(
            controller: widget.controller,
            state: state,
            initialFinishAyah: state.sleep?.finishAyah ?? true,
          )
        : _SleepActive(
            controller: widget.controller,
            state: state,
            onChange: () => setState(() => _changing = true),
          ),
  );
}

enum _SleepKind { preset, custom, endOfRange }

class _SleepSetup extends StatefulWidget {
  const _SleepSetup({
    required this.controller,
    required this.state,
    required this.initialFinishAyah,
  });

  final QuranAudioController controller;
  final QuranAudioState state;
  final bool initialFinishAyah;

  @override
  State<_SleepSetup> createState() => _SleepSetupState();
}

class _SleepSetupState extends State<_SleepSetup> {
  _SleepKind _kind = _SleepKind.preset;
  Duration _preset = quranSleepChoices[1];
  int _hours = 0;
  int _minutes = 20;
  late bool _finishAyah = widget.initialFinishAyah;

  Duration get _custom => Duration(hours: _hours, minutes: _minutes);

  String _length(BuildContext context, Duration d) {
    final l10n = AppLocalizations.of(context);
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h == 0) return l10n.quranSleepMinutes(context.qn(m));
    return l10n.quranSleepDuration(context.qn(h), context.qn(m));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    // An ayah repeating without end never reaches the end of the range.
    final endOk = !widget.state.options.ayahForever;
    final kind = !endOk && _kind == _SleepKind.endOfRange
        ? _SleepKind.preset
        : _kind;
    final valid = kind != _SleepKind.custom || _custom > Duration.zero;
    final String action = switch (kind) {
      _SleepKind.preset => l10n.quranSleepStartMinutes(
        _length(context, _preset),
      ),
      _SleepKind.custom => l10n.quranSleepStartMinutes(
        _length(context, _custom),
      ),
      _SleepKind.endOfRange => l10n.quranSleepStartEnd,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SheetHead(
          icon: Icons.bedtime_outlined,
          title: l10n.quranSleepTitle,
          subtitle: _rangeLine(context, widget.state),
        ),
        const SizedBox(height: AppSpacing.md),
        _ChoiceGrid(
          perRow: 4,
          children: [
            for (final d in quranSleepChoices)
              _Choice(
                key: Key('sleep-${d.inMinutes}'),
                label: l10n.quranSleepMinutes(context.qn(d.inMinutes)),
                selected: kind == _SleepKind.preset && _preset == d,
                onTap: () => setState(() {
                  _kind = _SleepKind.preset;
                  _preset = d;
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _OptionTile(
          key: const Key('sleep-custom'),
          icon: Icons.schedule_rounded,
          title: l10n.quranSleepCustom,
          subtitle: kind == _SleepKind.custom
              ? _length(context, _custom)
              : null,
          selected: kind == _SleepKind.custom,
          onTap: () => setState(() => _kind = _SleepKind.custom),
        ),
        if (kind == _SleepKind.custom) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _Stepper(
                  key: const Key('sleep-hours'),
                  label: l10n.quranSleepHours,
                  value: _hours,
                  min: 0,
                  max: 12,
                  step: 1,
                  onChanged: (v) => setState(() => _hours = v),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _Stepper(
                  key: const Key('sleep-minutes'),
                  label: l10n.quranSleepMins,
                  value: _minutes,
                  min: 0,
                  max: 55,
                  step: 5,
                  onChanged: (v) => setState(() => _minutes = v),
                ),
              ),
            ],
          ),
          if (!valid) _note(context, l10n.quranSleepCustomInvalid),
        ],
        const SizedBox(height: AppSpacing.sm),
        _OptionTile(
          key: const Key('sleep-end'),
          icon: Icons.flag_outlined,
          title: l10n.quranSleepEndOfRange,
          subtitle: endOk
              ? l10n.quranSleepEndOfRangeHint
              : l10n.quranSleepEndOfRangeOff,
          selected: kind == _SleepKind.endOfRange,
          onTap: endOk
              ? () => setState(() => _kind = _SleepKind.endOfRange)
              : null,
        ),
        if (kind != _SleepKind.endOfRange) ...[
          const SizedBox(height: AppSpacing.sm),
          SwitchListTile(
            key: const Key('sleep-finish-ayah'),
            contentPadding: EdgeInsets.zero,
            value: _finishAyah,
            activeThumbColor: tokens.quranAccent,
            title: Text(
              l10n.quranSleepFinishAyah,
              style: theme.textTheme.titleSmall?.copyWith(
                color: tokens.textPrimary,
              ),
            ),
            subtitle: Text(
              l10n.quranSleepFinishAyahHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            onChanged: (v) => setState(() => _finishAyah = v),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          key: const Key('sleep-start'),
          style: _primary(context),
          onPressed: valid
              ? () {
                  widget.controller.setSleepTimer(switch (kind) {
                    _SleepKind.preset => QuranSleepTimer.after(
                      _preset,
                      finishAyah: _finishAyah,
                    ),
                    _SleepKind.custom => QuranSleepTimer.after(
                      _custom,
                      finishAyah: _finishAyah,
                    ),
                    _SleepKind.endOfRange => const QuranSleepTimer.endOfRange(),
                  });
                  Navigator.of(context).pop();
                }
              : null,
          child: Text(
            action,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: valid ? tokens.quranOnAccent : tokens.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final enabled = onTap != null;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: selected ? tokens.quranSoft : tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected
                ? tokens.quranAccent.withValues(alpha: 0.6)
                : tokens.borderColor,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(icon, color: enabled ? tokens.quranInk : tokens.textMuted),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: enabled
                              ? tokens.textPrimary
                              : tokens.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle case final s?)
                        Text(
                          s,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                if (selected) Icon(Icons.check_rounded, color: tokens.quranInk),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// − value + for hours or minutes, kept within [min]..[max].
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
    super.key,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
          Row(
            children: [
              IconButton(
                tooltip: '−',
                onPressed: value - step >= min
                    ? () => onChanged(value - step)
                    : null,
                icon: Icon(Icons.remove_rounded, color: tokens.textPrimary),
              ),
              Expanded(
                child: Semantics(
                  label: '$label ${context.qn(value)}',
                  excludeSemantics: true,
                  child: Text(
                    context.qn(value),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: '+',
                onPressed: value + step <= max
                    ? () => onChanged(value + step)
                    : null,
                icon: Icon(Icons.add_rounded, color: tokens.textPrimary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The running timer: time left with a ring, finish-the-ayah, +5 / +10,
/// change, cancel. Its tick only redraws; the timer itself is the
/// player's, so it runs with the screen off and no sheet open.
class _SleepActive extends StatefulWidget {
  const _SleepActive({
    required this.controller,
    required this.state,
    required this.onChange,
  });

  final QuranAudioController controller;
  final QuranAudioState state;
  final VoidCallback onChange;

  @override
  State<_SleepActive> createState() => _SleepActiveState();
}

class _SleepActiveState extends State<_SleepActive> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    if (widget.state.sleepEndsAt != null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final s = widget.state;
    final timer = s.sleep!;
    final ends = s.sleepEndsAt;
    final total = timer.after;
    Duration? left;
    if (ends != null) {
      left = ends.difference(DateTime.now());
      if (left.isNegative) left = Duration.zero;
    }
    final fraction = left == null || total == null || total.inMilliseconds == 0
        ? 1.0
        : (left.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SheetHead(
          icon: Icons.bedtime_rounded,
          title: l10n.quranSleepActiveTitle,
          subtitle: _rangeLine(context, s),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (timer.endOfRange)
          _InfoLine(
            key: const Key('sleep-active-end'),
            icon: Icons.flag_outlined,
            text: l10n.quranSleepAtRangeEnd,
          )
        else ...[
          Center(
            child: SizedBox.square(
              dimension: 170,
              child: CustomPaint(
                painter: QuranRingPainter(
                  fraction: s.sleepFinishing ? 0 : fraction,
                  color: tokens.quranAccent,
                  track: tokens.progressTrack,
                  width: 10,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        quranClock(context, left ?? Duration.zero),
                        key: const Key('sleep-active-left'),
                        style: theme.textTheme.headlineLarge?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        l10n.quranSleepLeft,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _InfoLine(
            icon: s.sleepFinishing
                ? Icons.hourglass_bottom_rounded
                : Icons.check_circle_outline_rounded,
            text: s.sleepFinishing
                ? l10n.quranSleepTimeUp
                : timer.finishAyah
                ? l10n.quranSleepWillFinishAyah
                : l10n.quranSleepWillStopAtOnce,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              for (final m in const [5, 10]) ...[
                if (m == 10) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton(
                    key: Key('sleep-add-$m'),
                    onPressed: () => widget.controller.extendSleepTimer(
                      Duration(minutes: m),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.textPrimary,
                      side: BorderSide(color: tokens.quranAccent),
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(l10n.quranSleepAdd(context.qn(m))),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          key: const Key('sleep-change'),
          onPressed: widget.onChange,
          style: OutlinedButton.styleFrom(
            foregroundColor: tokens.textPrimary,
            side: BorderSide(color: tokens.borderColor),
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Text(l10n.quranSleepChange),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          key: const Key('sleep-cancel'),
          onPressed: () {
            widget.controller.setSleepTimer(null);
            Navigator.of(context).pop();
          },
          child: Text(
            l10n.quranSleepCancel,
            style: TextStyle(
              color: tokens.readableOn(
                tokens.dangerColor,
                tokens.pageBackground,
              ),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text, super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: tokens.quranInk),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: tokens.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

/// The same sheet frame, title row and choice for the other audio sheets
/// (batch 4: downloads and storage).
Future<T?> showQuranAudioSheet<T>(
  BuildContext context,
  WidgetBuilder builder,
) => _sheet<T>(context, builder);

class QuranAudioSheetHead extends _SheetHead {
  const QuranAudioSheetHead({
    required super.icon,
    required super.title,
    super.subtitle,
    super.key,
  });
}

class QuranAudioOption extends _Choice {
  const QuranAudioOption({
    required super.label,
    required super.selected,
    required super.onTap,
    super.semanticLabel,
    super.key,
  });
}

class QuranAudioChoiceGrid extends _ChoiceGrid {
  const QuranAudioChoiceGrid({
    required super.children,
    super.perRow,
    super.key,
  });
}
