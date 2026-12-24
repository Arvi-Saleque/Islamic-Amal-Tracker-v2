import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../quran/presentation/widgets/quran_look.dart';
import '../application/journey_controller.dart';
import '../domain/journey_engine.dart';
import '../domain/journey_models.dart';
import '../domain/journey_stats.dart';
import 'journey_screen.dart';
import 'journey_session_screen.dart';
import 'journey_setup_screen.dart';
import 'journey_texts.dart';

/// "দৈনিক কুরআন জার্নি" at the top of the Quran page (J5, প১): today's
/// ring, where today starts, and one tap to read or listen. Its look
/// follows the day: not set up, not started, half way, done, on a break.
class JourneyHomeCard extends ConsumerStatefulWidget {
  const JourneyHomeCard({super.key});

  @override
  ConsumerState<JourneyHomeCard> createState() => _JourneyHomeCardState();
}

class _JourneyHomeCardState extends ConsumerState<JourneyHomeCard> {
  @override
  void initState() {
    super.initState();
    unawaited(ref.read(journeyControllerProvider.notifier).load());
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(journeyControllerProvider);
    if (!view.loaded) return const SizedBox.shrink();
    final t = JourneyTexts.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final j = view.journey;
    final radius = BorderRadius.circular(tokens.cardRadius);

    if (j == null || j.isCompleted) {
      return _Shell(
        key: const Key('journey-home-card'),
        onTap: () => openJourneySetup(context),
        child: Row(
          children: [
            const _Badge(icon: Icons.auto_stories_rounded),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    j == null ? t.pitch : t.completedJourney,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: tokens.quranAccent,
                foregroundColor: tokens.quranOnAccent,
              ),
              onPressed: () => openJourneySetup(context),
              child: Text(j == null ? t.startJourney : t.newJourney),
            ),
          ],
        ),
      );
    }

    final now = DateTime.now();
    final day = journeyDayOf(j, journeyDayKey(now));
    final goal = day.goalSeconds;
    final done = day.activeSeconds;
    final progress = goal <= 0 ? 0.0 : (done / goal).clamp(0.0, 1.0);
    final paused = j.config.status == JourneyStatus.paused;
    final complete = day.completed;
    final streak = journeyStreak(j, now);
    final pos = j.position;
    final goalMinutes = (goal / 60).ceil();
    final leftMinutes = ((goal - done) / 60).ceil().clamp(1, 999);
    final listenMode =
        j.config.mode == JourneyMode.listen ||
        j.config.mode == JourneyMode.listenAlong;

    final String line1;
    final String line2;
    if (paused) {
      line1 = t.pausedLine;
      line2 = t.fromRef(pos.surah, pos.ayah);
    } else if (complete) {
      line1 = t.doneToday(goalMinutes);
      line2 = t.tomorrowFrom(pos.surah, pos.ayah);
    } else if (done > 0) {
      line1 = t.leftToday(leftMinutes);
      line2 = t.fromRef(pos.surah, pos.ayah);
    } else {
      line1 = t.todayGoal(goalMinutes);
      line2 = t.fromRef(pos.surah, pos.ayah);
    }

    final interrupted = view.interrupted != null;
    return Semantics(
      container: true,
      child: Material(
        key: const Key('journey-home-card'),
        color: tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: tokens.quranAccent.withValues(alpha: 0.45)),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () => openJourneyPage(context),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: tokens.quranInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (streak > 0)
                      _Pill(
                        icon: Icons.local_fire_department_rounded,
                        label: t.streak(streak),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    JourneyRing(
                      progress: paused ? 0 : progress,
                      complete: complete,
                      size: 64,
                      child: complete
                          ? Icon(
                              Icons.check_rounded,
                              color: tokens.successColor,
                              size: 30,
                            )
                          : Icon(
                              paused
                                  ? Icons.pause_rounded
                                  : Icons.menu_book_rounded,
                              color: paused
                                  ? tokens.textMuted
                                  : tokens.quranInk,
                              size: 26,
                            ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line1,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            line2,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (interrupted) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    t.interrupted,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    if (interrupted) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => unawaited(
                            ref
                                .read(journeyControllerProvider.notifier)
                                .recoverInterrupted(),
                          ),
                          child: Text(t.keepIt),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.quranAccent,
                            foregroundColor: tokens.quranOnAccent,
                          ),
                          onPressed: () async {
                            await ref
                                .read(journeyControllerProvider.notifier)
                                .continueInterrupted();
                            if (context.mounted) {
                              await openJourneySession(context, resume: true);
                            }
                          },
                          child: Text(t.goOn),
                        ),
                      ),
                    ] else if (paused)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => unawaited(
                            ref
                                .read(journeyControllerProvider.notifier)
                                .setPaused(false),
                          ),
                          child: Text(t.resume),
                        ),
                      )
                    else ...[
                      Expanded(
                        child: FilledButton.icon(
                          key: const Key('journey-home-read'),
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.quranAccent,
                            foregroundColor: tokens.quranOnAccent,
                          ),
                          onPressed: () => openJourneySession(
                            context,
                            mode: listenMode ? JourneyMode.read : null,
                          ),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            complete
                                ? t.readMore
                                : done > 0
                                ? t.continueReading
                                : t.startToday,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('journey-home-listen'),
                          onPressed: () => openJourneySession(
                            context,
                            mode: JourneyMode.listenAlong,
                          ),
                          icon: const Icon(Icons.headphones_rounded),
                          label: Text(t.listen),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Shell extends StatelessWidget {
  const _Shell({required this.child, required this.onTap, super.key});

  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(tokens.cardRadius);
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: tokens.quranAccent.withValues(alpha: 0.45)),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: child,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: tokens.quranInk, size: 28),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(tokens.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: tokens.warningColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: tokens.quranInk,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Today's ring: the part done in the Quran colour, a full ring in the
/// theme's success colour when the target is met.
class JourneyRing extends StatelessWidget {
  const JourneyRing({
    required this.progress,
    required this.size,
    this.complete = false,
    this.child,
    super.key,
  });

  final double progress;
  final double size;
  final bool complete;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: complete ? 1 : progress,
          color: complete ? tokens.successColor : tokens.quranAccent,
          track: tokens.progressTrack,
          stroke: size / 10,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.stroke,
  });

  final double progress;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final inner = rect.deflate(stroke / 2);
    canvas.drawArc(
      inner,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (progress <= 0) return;
    canvas.drawArc(
      inner,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}
