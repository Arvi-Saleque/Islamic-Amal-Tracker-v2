import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';
import 'home_section_header.dart';

// ─── Public entry point ───────────────────────────────────────────────────────

/// Premium prayer card shown on the home dashboard.
///
/// Shows a next-prayer countdown banner and per-prayer status chips when
/// prayer times are configured, or a friendly setup CTA when they are not.
class HomePrayerFocusCard extends ConsumerWidget {
  const HomePrayerFocusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final today = DateTime.now();

    final prayerAsync = ref.watch(homePrayerSummaryProvider);
    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    final timesAsync = ref.watch(prayerTimesProvider(today));

    return prayerAsync.when(
      loading: () => PremiumLoadingCard(accentColor: tokens.prayerAccent),
      error: (e, _) => PremiumErrorCard(message: e.toString()),
      data: (summary) {
        final settings = settingsAsync.asData?.value;
        final isConfigured = settings?.hasLocation ?? false;
        final times = timesAsync.asData?.value;

        _NextPrayerInfo? nextPrayer;
        if (times != null) {
          nextPrayer = _computeNextPrayer(times);
        }

        return _PrayerCard(
          summary: summary,
          isConfigured: isConfigured,
          times: times,
          timesLoading: timesAsync.isLoading,
          nextPrayer: nextPrayer,
        );
      },
    );
  }
}

// ─── Internal data holder ─────────────────────────────────────────────────────

class _NextPrayerInfo {
  const _NextPrayerInfo({required this.name, required this.scheduledTime});

  /// Lowercase prayer name: 'fajr' | 'dhuhr' | 'asr' | 'maghrib' | 'isha'
  final String name;
  final DateTime scheduledTime;
}

// ─── Pure functions ───────────────────────────────────────────────────────────

_NextPrayerInfo? _computeNextPrayer(DailyPrayerTimes times) {
  final now = DateTime.now();
  final d = times.date;
  for (final entry in times.entries()) {
    final scheduled = DateTime(
      d.year,
      d.month,
      d.day,
      entry.time.hour,
      entry.time.minute,
    );
    if (scheduled.isAfter(now)) {
      return _NextPrayerInfo(name: entry.name, scheduledTime: scheduled);
    }
  }
  return null;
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

// ─── Root card ────────────────────────────────────────────────────────────────

class _PrayerCard extends StatelessWidget {
  const _PrayerCard({
    required this.summary,
    required this.isConfigured,
    required this.timesLoading,
    this.times,
    this.nextPrayer,
  });

  final HomePrayerSummary summary;
  final bool isConfigured;
  final bool timesLoading;
  final DailyPrayerTimes? times;
  final _NextPrayerInfo? nextPrayer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return PremiumCard(
      accent: tokens.prayerAccent,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionHeader(
            icon: Icons.mosque_outlined,
            label: l10n.homePrayerTitle,
            accent: tokens.prayerAccent,
            trailing: _CountBadge(
              text:
                  '${summary.completed}/${summary.total} ${l10n.homeCompletedTargets}',
              accent: tokens.prayerAccent,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (!isConfigured)
            const _PrayerSetupCta()
          else ...[
            _NextPrayerBanner(
              times: times,
              timesLoading: timesLoading,
              nextPrayer: nextPrayer,
            ),
            if (summary.prayers.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              _PrayerStatusRow(
                prayers: summary.prayers,
                nextPrayerName: nextPrayer?.name,
              ),
            ],
          ],
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.go('/prayer'),
              style: TextButton.styleFrom(
                foregroundColor: tokens.prayerAccent,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text('${l10n.homeOpenPrayer} →'),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Setup CTA ────────────────────────────────────────────────────────────────

class _PrayerSetupCta extends StatelessWidget {
  const _PrayerSetupCta();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.prayerAccent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.mosque_outlined,
                color: tokens.prayerAccent,
                size: AppIconSizes.lg,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.homePrayerTimesNotConfiguredTitle,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.homePrayerTimesNotConfiguredSubtitle,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: AppLineHeights.normal,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PremiumPillButton(
            label: l10n.homeSetLocation,
            onPressed: () => context.go('/prayer'),
            accentColor: tokens.prayerAccent,
            leadingIcon: Icons.my_location_rounded,
          ),
        ],
      ),
    );
  }
}

// ─── Next-prayer banner ───────────────────────────────────────────────────────

class _NextPrayerBanner extends StatelessWidget {
  const _NextPrayerBanner({
    required this.timesLoading,
    this.times,
    this.nextPrayer,
  });

  final bool timesLoading;
  final DailyPrayerTimes? times;
  final _NextPrayerInfo? nextPrayer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final decoration = BoxDecoration(
      color: tokens.cardBackgroundSoft,
      borderRadius: BorderRadius.circular(AppRadius.lg),
    );

    // Still fetching times from network
    if (timesLoading && times == null) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: decoration,
        child: Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: tokens.prayerAccent,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              l10n.homeProgressLoading,
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ],
        ),
      );
    }

    // Times unavailable (network error)
    if (times == null) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: decoration,
        child: Row(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              color: tokens.textMuted,
              size: AppIconSizes.md,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                l10n.homeProgressError,
                style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
              ),
            ),
          ],
        ),
      );
    }

    // All prayers completed for the day
    if (nextPrayer == null) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: decoration,
        child: Row(
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              color: tokens.successColor,
              size: AppIconSizes.md,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                l10n.homeAllPrayersCompleted,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isNow =
        nextPrayer!.scheduledTime.difference(DateTime.now()).inSeconds < 60;
    final countdownText = isNow
        ? l10n.homeCountdownStartingNow
        : _countdownLabel(nextPrayer!.scheduledTime, l10n);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: decoration,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.homeNextPrayer,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.textMuted,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _prayerLabel(nextPrayer!.name, l10n),
                  style: textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  _formatTime(context, nextPrayer!.scheduledTime),
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.access_time_rounded,
                color: tokens.warningColor,
                size: AppIconSizes.md,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                countdownText,
                style: textTheme.titleMedium?.copyWith(
                  color: tokens.warningColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Prayer status row ────────────────────────────────────────────────────────

class _PrayerStatusRow extends StatelessWidget {
  const _PrayerStatusRow({required this.prayers, this.nextPrayerName});

  final List<HomePrayerItem> prayers;
  final String? nextPrayerName;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < prayers.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _PrayerChip(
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

class _PrayerChip extends StatelessWidget {
  const _PrayerChip({required this.item, required this.isNext});

  final HomePrayerItem item;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final (bg, fg, icon) = _chipAppearance(tokens, item.status, isNext);

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.sm,
        horizontal: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: isNext
            ? [
                BoxShadow(
                  color: tokens.prayerAccent.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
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

  (Color, Color, IconData) _chipAppearance(
    AppThemeTokens tokens,
    String status,
    bool isNext,
  ) {
    if (isNext) {
      return (
        tokens.prayerAccent,
        tokens.textInverse,
        Icons.access_time_rounded,
      );
    }
    return switch (status) {
      'prayed' => (
        tokens.successColor,
        tokens.textInverse,
        Icons.check_rounded,
      ),
      'missed' => (tokens.dangerColor, tokens.textInverse, Icons.close_rounded),
      'kaza' => (
        tokens.warningColor,
        tokens.textInverse,
        Icons.schedule_rounded,
      ),
      'excused' => (
        tokens.cardBackgroundSoft,
        tokens.textMuted,
        Icons.remove_rounded,
      ),
      _ => (tokens.cardBackgroundSoft, tokens.textMuted, Icons.circle_outlined),
    };
  }
}

// ─── Count badge ──────────────────────────────────────────────────────────────

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.text, required this.accent});

  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: textTheme.labelMedium?.copyWith(
          color: accent,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
