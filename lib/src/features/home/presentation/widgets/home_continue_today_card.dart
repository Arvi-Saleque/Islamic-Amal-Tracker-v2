import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/prayer_name_localizer.dart';
import '../../../prayer/domain/prayer_window_resolver.dart';
import '../../../prayer/presentation/kaza_screen.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';

class HomeContinueTodayCard extends ConsumerWidget {
  const HomeContinueTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final prayerAsync = ref.watch(homePrayerSummaryProvider);
    final amalAsync = ref.watch(homeAmalSummaryProvider);
    final dhikrAsync = ref.watch(homeDhikrSummaryProvider);
    final isLoading =
        prayerAsync.isLoading || amalAsync.isLoading || dhikrAsync.isLoading;
    if (isLoading) {
      return _SmartStatusCard(
        title: l10n.homeSmartLoadingTitle,
        subtitle: l10n.homeSmartLoadingSubtitle,
        isLoading: true,
      );
    }

    final hasError =
        prayerAsync.hasError || amalAsync.hasError || dhikrAsync.hasError;
    if (hasError) {
      return _SmartStatusCard(
        title: l10n.homeSmartErrorTitle,
        subtitle: l10n.homeSmartErrorSubtitle,
      );
    }

    final action = _resolveAction(
      context,
      prayerAsync.requireValue,
      ref.watch(homePrayerHeroProvider),
      amalAsync.requireValue,
      dhikrAsync.requireValue,
      l10n,
    );
    final accent = _actionAccent(tokens, action.destination);

    return Material(
      color: tokens.cardBackground.withValues(alpha: 0),
      child: InkWell(
        onTap: () => _openAction(context, action.destination),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tokens.homeContinueCardBackground,
                tokens.elevatedCardBackground,
              ],
            ),
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: accent.withValues(alpha: 0.32)),
            boxShadow: [
              BoxShadow(
                color: tokens.shadowColor.withValues(alpha: 0.1),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -24,
                top: -28,
                child: _DecorativeHalo(accent: accent, size: 112),
              ),
              Positioned(
                right: 44,
                bottom: -35,
                child: _DecorativeHalo(accent: accent, size: 72),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ActionIcon(icon: action.icon, accent: accent),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.homeSmartGuidanceTitle.toUpperCase(),
                                style: TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10.5,
                                  letterSpacing: 0.9,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                l10n.homeSmartGuidanceDescription,
                                style: TextStyle(
                                  color: tokens.textSecondary,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 11.5,
                                  height: AppLineHeights.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      action.title,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                        height: AppLineHeights.compact,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      action.subtitle,
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w500,
                        fontSize: 12.5,
                        height: AppLineHeights.normal,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ReasonPanel(reason: action.reason, accent: accent),
                    const SizedBox(height: AppSpacing.md),
                    _ActionFooter(label: action.ctaLabel, accent: accent),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmartStatusCard extends StatelessWidget {
  const _SmartStatusCard({
    required this.title,
    required this.subtitle,
    this.isLoading = false,
  });

  final String title;
  final String subtitle;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final accent = isLoading ? tokens.primaryAccent : tokens.warningColor;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.homeContinueCardBackground,
            tokens.elevatedCardBackground,
          ],
        ),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(color: accent.withValues(alpha: 0.2)),
            ),
            alignment: Alignment.center,
            child: isLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: accent,
                      strokeWidth: 2,
                    ),
                  )
                : Icon(Icons.info_outline_rounded, color: accent, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.homeSmartGuidanceTitle.toUpperCase(),
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                    letterSpacing: 0.75,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    height: AppLineHeights.compact,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w500,
                    fontSize: 11.5,
                    height: AppLineHeights.normal,
                  ),
                ),
                if (isLoading) ...[
                  const SizedBox(height: AppSpacing.sm),
                  const _LoadingSkeleton(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      children: [
        _SkeletonBar(width: 64, color: tokens.primaryAccent),
        const SizedBox(width: AppSpacing.xs),
        _SkeletonBar(width: 42, color: tokens.homeProgressAccent),
      ],
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 4,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({required this.icon, required this.accent});

  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        shape: BoxShape.circle,
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: accent, size: 23),
    );
  }
}

class _ReasonPanel extends StatelessWidget {
  const _ReasonPanel({required this.reason, required this.accent});

  final String reason;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.auto_awesome_outlined, color: accent, size: 15),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.homeSmartWhyThisSuggestion.toUpperCase(),
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w900,
                    fontSize: 9,
                    letterSpacing: 0.65,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  reason,
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                    height: AppLineHeights.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionFooter extends StatelessWidget {
  const _ActionFooter({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.24),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: tokens.textInverse,
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(width: 5),
              Icon(
                Icons.arrow_forward_rounded,
                color: tokens.textInverse,
                size: 15,
              ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bolt_rounded,
              color: accent.withValues(alpha: 0.8),
              size: 15,
            ),
            const SizedBox(width: 3),
            Text(
              AppLocalizations.of(context).homeSmartUpdatesToday,
              style: TextStyle(
                color: tokens.textMuted,
                fontWeight: FontWeight.w600,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DecorativeHalo extends StatelessWidget {
  const _DecorativeHalo({required this.accent, required this.size});

  final Color accent;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: accent.withValues(alpha: 0.08), width: 12),
      ),
    );
  }
}

enum _ActionDestination { prayer, kaza, amal, dhikr, stats, home }

class _ContinueAction {
  const _ContinueAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.reason,
    required this.ctaLabel,
    required this.destination,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String reason;
  final String ctaLabel;
  final _ActionDestination destination;
}

_ContinueAction _resolveAction(
  BuildContext context,
  HomePrayerSummary prayer,
  HomePrayerHeroState prayerHero,
  HomeAmalSummary amal,
  HomeDhikrSummary dhikr,
  AppLocalizations l10n,
) {
  if (prayerHero.status == HomePrayerHeroStatus.notConfigured) {
    return _ContinueAction(
      icon: Icons.location_on_outlined,
      title: l10n.homeSmartSetPrayerTimesTitle,
      subtitle: l10n.homeSmartSetPrayerTimesSubtitle,
      reason: l10n.homeSmartSetPrayerTimesReason,
      ctaLabel: l10n.homeSmartSetPrayerTimesAction,
      destination: _ActionDestination.prayer,
    );
  }

  final activePrayer = _activePrayerCandidate(prayer, prayerHero);
  if (activePrayer != null) {
    final prayerName = _localizePrayer(context, activePrayer);
    return _ContinueAction(
      icon: Icons.mosque_outlined,
      title: l10n.homeSmartCompletePrayerTitle(prayerName),
      subtitle: l10n.homeSmartCompletePrayerSubtitle,
      reason: l10n.homeSmartCompletePrayerReason(prayerName),
      ctaLabel: l10n.homeSmartOpenPrayerAction,
      destination: _ActionDestination.prayer,
    );
  }

  final missedPrayer = _missedPrayerCandidate(prayer);
  if (missedPrayer != null) {
    final prayerName = _localizePrayer(context, missedPrayer);
    if (missedPrayer.isJumuah) {
      return _ContinueAction(
        icon: Icons.event_repeat_rounded,
        title: l10n.homeSmartMissedJumuahTitle,
        subtitle: l10n.homeSmartMissedJumuahSubtitle,
        reason: l10n.homeSmartMissedJumuahReason,
        ctaLabel: l10n.homeSmartOpenPrayerAction,
        destination: _ActionDestination.prayer,
      );
    }
    return _ContinueAction(
      icon: Icons.event_repeat_rounded,
      title: l10n.homeSmartMissedPrayerTitle(prayerName),
      subtitle: l10n.homeSmartMissedPrayerSubtitle,
      reason: l10n.homeSmartMissedPrayerReason,
      ctaLabel: l10n.homeSmartOpenKazaAction,
      destination: _ActionDestination.kaza,
    );
  }

  final upcomingPrayer = _upcomingPrayerCandidate(prayerHero);
  if (upcomingPrayer != null) {
    final prayerName = PrayerNameLocalizer.localizeWindowType(
      context,
      upcomingPrayer.type,
    );
    final countdown = AppTimeFormatter.formatCountdown(
      l10n,
      upcomingPrayer.time,
    );
    return _ContinueAction(
      icon: Icons.notifications_active_outlined,
      title: l10n.homeSmartUpcomingPrayerTitle(prayerName, countdown),
      subtitle: l10n.homeSmartUpcomingPrayerSubtitle,
      reason: l10n.homeSmartUpcomingPrayerReason,
      ctaLabel: l10n.homeSmartPrepareAction,
      destination: _ActionDestination.prayer,
    );
  }

  final activeDhikr = _activeDhikrCandidate(dhikr);
  if (activeDhikr != null) {
    return _ContinueAction(
      icon: Icons.track_changes_outlined,
      title: l10n.homeSmartContinueDhikrTitle(activeDhikr.name),
      subtitle: l10n.homeSmartContinueDhikrSubtitle,
      reason: l10n.homeSmartContinueDhikrReason,
      ctaLabel: l10n.homeSmartContinueAction,
      destination: _ActionDestination.dhikr,
    );
  }

  final amalItem = _nextAmalCandidate(amal);
  if (amalItem != null) {
    return _ContinueAction(
      icon: Icons.checklist_rounded,
      title: amalItem.isPartial
          ? l10n.homeSmartContinueAmalTitle(amalItem.name)
          : l10n.homeSmartStartAmalTitle(amalItem.name),
      subtitle: l10n.homeSmartAmalSubtitle,
      reason: l10n.homeSmartAmalReason,
      ctaLabel: amalItem.isPartial
          ? l10n.homeSmartContinueAction
          : l10n.homeSmartStartAction,
      destination: _ActionDestination.amal,
    );
  }

  final dhikrItem = _nextDhikrCandidate(dhikr);
  if (dhikrItem != null) {
    return _ContinueAction(
      icon: Icons.track_changes_outlined,
      title: l10n.homeSmartStartDhikrTitle(dhikrItem.name),
      subtitle: l10n.homeSmartStartDhikrSubtitle,
      reason: l10n.homeSmartStartDhikrReason,
      ctaLabel: l10n.homeSmartStartAction,
      destination: _ActionDestination.dhikr,
    );
  }

  return _ContinueAction(
    icon: Icons.workspace_premium_outlined,
    title: l10n.homeSmartDoneTitle,
    subtitle: l10n.homeSmartDoneSubtitle,
    reason: l10n.homeSmartDoneReason,
    ctaLabel: l10n.homeSmartViewProgressAction,
    destination: _ActionDestination.stats,
  );
}

HomePrayerItem? _activePrayerCandidate(
  HomePrayerSummary? prayer,
  HomePrayerHeroState prayerHero,
) {
  if (prayer == null) return null;
  final fardType = _fardTypeFromWindowType(prayerHero.currentWindowType);
  if (fardType == null) return null;

  for (final item in prayer.prayers) {
    final matchesName =
        item.type == fardType ||
        (fardType == HomePrayerType.dhuhr &&
            item.type == HomePrayerType.jumuah);
    if (matchesName && item.status == FardStatus.notMarked) return item;
  }
  return null;
}

HomePrayerItem? _missedPrayerCandidate(HomePrayerSummary? prayer) {
  if (prayer == null) return null;
  for (final item in prayer.prayers) {
    if (item.status == FardStatus.missed) return item;
  }
  return null;
}

({PrayerWindowType type, DateTime time})? _upcomingPrayerCandidate(
  HomePrayerHeroState prayerHero,
) {
  final type = prayerHero.nextWindowType;
  final time = prayerHero.nextPrayerTime;
  if (type == null || time == null) return null;

  final remaining = time.difference(DateTime.now());
  if (remaining.isNegative || remaining > const Duration(hours: 1)) {
    return null;
  }
  return (type: type, time: time);
}

HomePrayerType? _fardTypeFromWindowType(PrayerWindowType? type) {
  return switch (type) {
    PrayerWindowType.fajr => HomePrayerType.fajr,
    PrayerWindowType.dhuhr => HomePrayerType.dhuhr,
    PrayerWindowType.asr => HomePrayerType.asr,
    PrayerWindowType.maghrib => HomePrayerType.maghrib,
    PrayerWindowType.isha => HomePrayerType.isha,
    _ => null,
  };
}

HomeAmalItem? _nextAmalCandidate(HomeAmalSummary? amal) {
  if (amal == null || amal.completed >= amal.total) return null;
  return amal.topItems.firstOrNull;
}

HomeDhikrItem? _activeDhikrCandidate(HomeDhikrSummary? dhikr) {
  if (dhikr == null) return null;
  return dhikr.topActiveItems
      .where((item) => item.completedCount > 0)
      .firstOrNull;
}

HomeDhikrItem? _nextDhikrCandidate(HomeDhikrSummary? dhikr) {
  if (dhikr == null || dhikr.allItemsCompleted || dhikr.totalItems == 0) {
    return null;
  }
  return dhikr.topActiveItems.firstOrNull;
}

String _localizePrayer(BuildContext context, HomePrayerItem item) {
  return PrayerNameLocalizer.localize(context, item.type.name);
}

Color _actionAccent(AppThemeTokens tokens, _ActionDestination destination) {
  return switch (destination) {
    _ActionDestination.prayer => tokens.prayerAccent,
    _ActionDestination.kaza => tokens.warningColor,
    _ActionDestination.amal => tokens.amalAccent,
    _ActionDestination.dhikr => tokens.dhikrAccent,
    _ActionDestination.stats => tokens.homeProgressAccent,
    _ActionDestination.home => tokens.primaryAccent,
  };
}

void _openAction(BuildContext context, _ActionDestination destination) {
  switch (destination) {
    case _ActionDestination.prayer:
      context.go('/prayer');
    case _ActionDestination.kaza:
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const KazaScreen()));
    case _ActionDestination.amal:
      context.go('/amal');
    case _ActionDestination.dhikr:
      context.go('/dhikr');
    case _ActionDestination.stats:
      context.go('/stats');
    case _ActionDestination.home:
      context.go('/');
  }
}
