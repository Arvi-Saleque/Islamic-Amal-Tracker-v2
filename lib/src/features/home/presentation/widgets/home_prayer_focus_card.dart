import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../../../prayer/presentation/prayer_times_card.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';

class HomePrayerFocusCard extends ConsumerWidget {
  const HomePrayerFocusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homePrayerHeroProvider);
    return _DarkPrayerCard(
      state: state,
      onRetry: () {
        final today = AppDateUtils.dateOnly(DateTime.now());
        ref.invalidate(prayerTimesProvider(today));
        ref.invalidate(homePrayerHeroProvider);
      },
    );
  }
}

class _DarkPrayerCard extends StatelessWidget {
  const _DarkPrayerCard({required this.state, required this.onRetry});

  final HomePrayerHeroState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final summary = state.summary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go('/prayer'),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Ink(
          decoration: BoxDecoration(
            color: tokens.homePrayerCardBackground,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            boxShadow: [
              BoxShadow(
                color: tokens.homePrayerCardBackground.withValues(alpha: 0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _HeroMessagePanel(state: state, onRetry: onRetry),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  _PrayerArcRing(
                    completed: summary.completed,
                    total: summary.total,
                  ),
                ],
              ),
              if (summary.prayers.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _PrayerChipsRow(
                  prayers: summary.prayers,
                  nextPrayerName: state.nextPrayerName,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroMessagePanel extends StatelessWidget {
  const _HeroMessagePanel({required this.state, required this.onRetry});

  final HomePrayerHeroState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return switch (state.status) {
      HomePrayerHeroStatus.notConfigured => const _SetupPrompt(),
      HomePrayerHeroStatus.loading => const _PrayerTimesLoadingPanel(),
      HomePrayerHeroStatus.ready => _NextPrayerPanel(
        prayerName: state.nextPrayerName!,
        scheduledTime: state.nextPrayerTime!,
      ),
      HomePrayerHeroStatus.error => _PrayerTimesErrorPanel(onRetry: onRetry),
      HomePrayerHeroStatus.noMoreToday => const _NoMorePrayersPanel(),
    };
  }
}

class _PrayerTimesLoadingPanel extends StatelessWidget {
  const _PrayerTimesLoadingPanel();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: tokens.homeProgressAccent,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.homePrayerTimesFetchingToday,
          style: textTheme.bodyMedium?.copyWith(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const _PrayerSkeletonLine(widthFactor: 0.72),
        const SizedBox(height: AppSpacing.xs),
        const _PrayerSkeletonLine(widthFactor: 0.48),
      ],
    );
  }
}

class _NextPrayerPanel extends StatelessWidget {
  const _NextPrayerPanel({
    required this.prayerName,
    required this.scheduledTime,
  });

  final String prayerName;
  final DateTime scheduledTime;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final countdown = _countdownLabel(scheduledTime, l10n);
    final timeStr = _formatTime(context, scheduledTime);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.homeNextPrayer.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: tokens.homePrayerCardMuted,
            letterSpacing: 0.8,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _prayerLabel(prayerName, l10n),
          style: textTheme.headlineMedium?.copyWith(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w900,
            height: 1.1,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.xs),
        _PrayerInfoRow(icon: Icons.access_time_rounded, label: timeStr),
        const SizedBox(height: AppSpacing.xs),
        _PrayerInfoRow(icon: Icons.hourglass_empty_rounded, label: countdown),
      ],
    );
  }
}

class _PrayerTimesErrorPanel extends StatelessWidget {
  const _PrayerTimesErrorPanel({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.cloud_off_outlined,
          color: tokens.homePrayerCardMuted,
          size: AppIconSizes.lg,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.homePrayerTimesUnableToLoad,
          style: textTheme.titleSmall?.copyWith(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.homePrayerTimesCheckConnectionSettings,
          style: textTheme.bodySmall?.copyWith(
            color: tokens.homePrayerCardMuted,
            height: AppLineHeights.normal,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _PrayerHeroButton(
              label: l10n.homePrayerTimesRetry,
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
            ),
            _PrayerHeroButton(
              label: l10n.homePrayerSettingsButton,
              icon: Icons.tune_rounded,
              onPressed: () => showPrayerTimeSettings(context),
            ),
          ],
        ),
      ],
    );
  }
}

class _NoMorePrayersPanel extends StatelessWidget {
  const _NoMorePrayersPanel();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.homeNextPrayer.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: tokens.homePrayerCardMuted,
            letterSpacing: 0.8,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Icon(
          Icons.check_circle_outline_rounded,
          color: tokens.homeProgressAccent,
          size: AppIconSizes.lg,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.homeAllPrayersListedToday,
          style: textTheme.bodySmall?.copyWith(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SetupPrompt extends StatelessWidget {
  const _SetupPrompt();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.mosque_outlined,
          color: tokens.homePrayerCardMuted,
          size: AppIconSizes.lg,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.homePrayerTimesNotConfiguredTitle,
          style: textTheme.titleSmall?.copyWith(
            color: tokens.homePrayerCardText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.homePrayerTimesNotConfiguredSubtitle,
          style: textTheme.bodySmall?.copyWith(
            color: tokens.homePrayerCardMuted,
            height: AppLineHeights.normal,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.md),
        _PrayerHeroButton(
          label: l10n.homeSetLocation,
          icon: Icons.my_location_rounded,
          onPressed: () => showPrayerTimeSettings(context),
        ),
      ],
    );
  }
}

class _PrayerArcRing extends StatelessWidget {
  const _PrayerArcRing({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final progress = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.homeTodaysPrayers.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: tokens.homePrayerCardMuted,
            letterSpacing: 0.6,
            fontSize: 9,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          width: 90,
          height: 90,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: progress),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, animValue, _) {
              return CustomPaint(
                painter: _ArcPainter(
                  progress: animValue,
                  fillColor: tokens.homeProgressAccent,
                  trackColor: tokens.homeProgressAccentTrack,
                  strokeWidth: 10,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        total == 0 ? '0/0' : '$completed/$total',
                        style: textTheme.titleMedium?.copyWith(
                          color: tokens.homePrayerCardText,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        l10n.homeCompletedTargets,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.homePrayerCardMuted,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PrayerChipsRow extends StatelessWidget {
  const _PrayerChipsRow({required this.prayers, this.nextPrayerName});

  final List<HomePrayerItem> prayers;
  final String? nextPrayerName;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < prayers.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _DarkPrayerChip(
              item: prayers[i],
              isNext:
                  nextPrayerName != null &&
                  prayers[i].name.toLowerCase() ==
                      nextPrayerName!.toLowerCase(),
            ),
          ),
        ],
      ],
    );
  }
}

class _DarkPrayerChip extends StatelessWidget {
  const _DarkPrayerChip({required this.item, required this.isNext});

  final HomePrayerItem item;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final (bg, fg, icon) = _appearance(tokens, item.status, isNext);

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.sm,
        horizontal: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: isNext
              ? tokens.homeProgressAccent
              : tokens.homePrayerCardText.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: fg, size: AppIconSizes.option),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _prayerLabel(item.name, l10n),
            style: textTheme.labelSmall?.copyWith(color: fg, fontSize: 10),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  (Color, Color, IconData) _appearance(
    AppThemeTokens tokens,
    String status,
    bool isNext,
  ) {
    final chipBg = tokens.homePrayerCardText.withValues(alpha: 0.08);

    if (isNext) {
      return (
        tokens.homeProgressAccent.withValues(alpha: 0.15),
        tokens.homeProgressAccent,
        Icons.access_time_rounded,
      );
    }

    return switch (status) {
      'prayed' => (chipBg, tokens.successColor, Icons.check_circle_rounded),
      'missed' => (chipBg, tokens.dangerColor, Icons.close_rounded),
      'kaza' => (chipBg, tokens.warningColor, Icons.schedule_rounded),
      'excused' => (chipBg, tokens.homePrayerCardMuted, Icons.remove_rounded),
      _ => (
        chipBg,
        tokens.homePrayerCardMuted,
        Icons.radio_button_unchecked_rounded,
      ),
    };
  }
}

class _PrayerInfoRow extends StatelessWidget {
  const _PrayerInfoRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, color: tokens.homeProgressAccent, size: AppIconSizes.sm),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.homePrayerCardText,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _PrayerHeroButton extends StatelessWidget {
  const _PrayerHeroButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: AppIconSizes.option),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      style: FilledButton.styleFrom(
        backgroundColor: tokens.homeProgressAccent,
        foregroundColor: tokens.textInverse,
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        textStyle: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    );
  }
}

class _PrayerSkeletonLine extends StatelessWidget {
  const _PrayerSkeletonLine({required this.widthFactor});

  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        height: 8,
        decoration: BoxDecoration(
          color: tokens.homePrayerCardText.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter({
    required this.progress,
    required this.fillColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color fillColor;
  final Color trackColor;
  final double strokeWidth;

  static const double _sweepDeg = 270.0;
  static const double _startDeg = 135.0;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final startRad = _toRad(_startDeg);
    final sweepRad = _toRad(_sweepDeg);

    canvas.drawArc(rect, startRad, sweepRad, false, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      canvas.drawArc(rect, startRad, sweepRad * clamped, false, fillPaint);
    }
  }

  static double _toRad(double degrees) => degrees * math.pi / 180.0;

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.progress != progress ||
      old.fillColor != fillColor ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}

String _countdownLabel(DateTime scheduledTime, AppLocalizations l10n) {
  final remaining = scheduledTime.difference(DateTime.now());
  if (remaining.isNegative || remaining.inSeconds < 60) {
    return l10n.homeCountdownStartingNow;
  }
  final hours = remaining.inHours;
  final minutes = remaining.inMinutes % 60;
  if (hours > 0) return l10n.homeCountdownHoursMinutes(hours, minutes);
  return l10n.homeCountdownMinutes(minutes);
}

String _prayerLabel(String name, AppLocalizations l10n) =>
    switch (name.toLowerCase()) {
      'fajr' => l10n.fajr,
      'dhuhr' => l10n.dhuhr,
      'asr' => l10n.asr,
      'maghrib' => l10n.maghrib,
      'isha' => l10n.isha,
      'jumuah' => l10n.jumuah,
      _ => name,
    };

String _formatTime(BuildContext context, DateTime dt) {
  final tod = TimeOfDay.fromDateTime(dt);
  return MaterialLocalizations.of(context).formatTimeOfDay(tod);
}
