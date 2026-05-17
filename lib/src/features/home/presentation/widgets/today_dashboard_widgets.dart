import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../prayer/presentation/widgets/prayer_helpers.dart';
import '../../../tracker/presentation/dhikr/widgets/dhikr_helpers.dart';

// ─── Existing summary card ────────────────────────────────────────────────────

class TodayAsyncSummaryCard<T> extends StatelessWidget {
  const TodayAsyncSummaryCard({
    required this.value,
    required this.icon,
    required this.color,
    required this.title,
    required this.labelBuilder,
    super.key,
  });

  final AsyncValue<List<T>> value;
  final IconData icon;
  final Color color;
  final String title;
  final String Function(List<T> value) labelBuilder;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: (data) => TodayStatusCard(
        icon: icon,
        color: color,
        title: title,
        value: labelBuilder(data),
      ),
      error: (error, _) => TodayStatusCard(
        icon: Icons.error_outline,
        color: Theme.of(context).colorScheme.error,
        title: title,
        value: error.toString(),
      ),
      loading: () => TodayStatusCard(
        icon: icon,
        color: color,
        title: title,
        value: AppLocalizations.of(context).loadingFromLocalDatabase,
      ),
    );
  }
}

// ─── Existing prayer preview (kept for backward compat) ──────────────────────

class TodayPrayerPreview extends StatelessWidget {
  const TodayPrayerPreview({required this.prayerLogs, super.key});

  final AsyncValue<List<PrayerLog>> prayerLogs;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return prayerLogs.maybeWhen(
      data: (logs) {
        if (logs.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.prayerSetup,
              style: textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final log in logs) ...[
              TodayStatusCard(
                icon: Icons.mosque_outlined,
                color: context.tokens.prayer,
                title: l10n.todayPrayerSetupTitle(
                  log.isJumuah
                      ? l10n.jumuah
                      : _prayerNameLabel(l10n, log.prayerName),
                  log.fardRakat,
                ),
                value: l10n.todayPrayerSetupDetails(
                  _fardStatusLabel(l10n, log.fardStatus),
                  log.sunnahBeforeRakat,
                  log.sunnahAfterRakat,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

// ─── Existing status card ─────────────────────────────────────────────────────

class TodayStatusCard extends StatelessWidget {
  const TodayStatusCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    super.key,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return PremiumCard(
      accent: color,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumRoundIconBadge(
            icon: icon,
            accent: color,
            size: AppIconSizes.xl,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  value,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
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

// ─── NEW: Hero greeting header ────────────────────────────────────────────────

/// Premium hero banner with Islamic greeting and overall daily progress.
class TodayGreetingHeader extends StatelessWidget {
  const TodayGreetingHeader({
    required this.prayerLogs,
    required this.amalItems,
    required this.amalLogs,
    required this.dhikrItems,
    required this.dhikrLogs,
    super.key,
  });

  final AsyncValue<List<PrayerLog>> prayerLogs;
  final AsyncValue<List<TrackerItem>> amalItems;
  final AsyncValue<List<DailyAmalLog>> amalLogs;
  final AsyncValue<List<TrackerItem>> dhikrItems;
  final AsyncValue<List<DhikrLog>> dhikrLogs;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final overall = _overallProgress(
      prayerLogs: prayerLogs,
      amalItems: amalItems,
      amalLogs: amalLogs,
      dhikrItems: dhikrItems,
      dhikrLogs: dhikrLogs,
    );
    final overallPercent = (overall * 100).round();
    final dateStr = intl.DateFormat.yMMMMEEEEd(l10n.localeName).format(now);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.headerBackground,
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(tokens.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                PremiumRoundIconBadge(
                  icon: Icons.mosque_outlined,
                  accent: tokens.successColor,
                  size: tokens.iconBadgeSize,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'السَّلَامُ عَلَيْكُمْ',
                        style: textTheme.headlineMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w900,
                          height: AppLineHeights.arabic,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        dateStr,
                        style: textTheme.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                _OverallProgressBadge(percent: overallPercent),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PremiumProgressBar(
              progress: overall,
              accent: tokens.successColor,
              height: 12,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.todaysProgress,
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverallProgressBadge extends StatelessWidget {
  const _OverallProgressBadge({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.successColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: tokens.successColor.withValues(alpha: 0.28)),
      ),
      child: Text(
        '$percent%',
        style: textTheme.titleMedium?.copyWith(
          color: tokens.successColor,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

// ─── NEW: Prayer hero card ────────────────────────────────────────────────────

/// Prominent prayer status card showing all 5 (or 6 on Jumuah) prayers.
class TodayPrayerHeroCard extends StatelessWidget {
  const TodayPrayerHeroCard({required this.prayerLogs, super.key});

  final AsyncValue<List<PrayerLog>> prayerLogs;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return prayerLogs.when(
      loading: () => PremiumLoadingCard(accentColor: tokens.prayerAccent),
      error: (e, _) => PremiumErrorCard(message: e.toString()),
      data: (logs) {
        final sorted = sortPrayerLogs(logs);
        final completed = sorted.where(isPrayerCompleted).length;
        final total = sorted.length;
        final progress = total == 0 ? 0.0 : completed / total;

        return PremiumCard(
          accent: tokens.prayerAccent,
          glow: true,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PremiumRoundIconBadge(
                    icon: Icons.mosque_outlined,
                    accent: tokens.prayerAccent,
                    size: AppIconSizes.badge,
                    iconSize: AppIconSizes.md,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.prayerProgress,
                          style: textTheme.titleLarge?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          l10n.fardComplete,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.prayerAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: tokens.prayerAccent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      '$completed / $total',
                      style: textTheme.labelLarge?.copyWith(
                        color: tokens.prayerAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumProgressBar(
                progress: progress,
                accent: tokens.prayerAccent,
                height: 8,
              ),
              if (sorted.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final log in sorted) _PrayerStatusPill(log: log),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PrayerStatusPill extends StatelessWidget {
  const _PrayerStatusPill({required this.log});

  final PrayerLog log;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final status = displayStatusForLog(log);
    final color = prayerStatusColor(context, status);
    final icon = prayerStatusIcon(status);
    final name = prayerNameLabel(l10n, log.prayerName);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: color.withValues(alpha: 0.38),
              width: 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: color, size: AppIconSizes.md),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          name,
          style: textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontSize: 10,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

// ─── NEW: Section label ───────────────────────────────────────────────────────

/// Decorative section heading with icon + label.
class TodaySectionLabel extends StatelessWidget {
  const TodaySectionLabel({
    required this.label,
    required this.accent,
    required this.icon,
    super.key,
  });

  final String label;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;

    return Row(
      children: [
        Icon(icon, color: accent, size: AppIconSizes.md),
        const SizedBox(width: AppSpacing.sm),
        Text(
          label,
          style: textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

// ─── NEW: Amal summary card ───────────────────────────────────────────────────

/// Amal progress card with a short preview list of today's items.
class TodayAmalSummaryCard extends StatelessWidget {
  const TodayAmalSummaryCard({
    required this.items,
    required this.logs,
    super.key,
  });

  final AsyncValue<List<TrackerItem>> items;
  final AsyncValue<List<DailyAmalLog>> logs;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return items.when(
      loading: () => PremiumLoadingCard(accentColor: tokens.amalAccent),
      error: (e, _) => PremiumErrorCard(message: e.toString()),
      data: (itemList) {
        final logList = logs.asData?.value ?? [];
        final logMap = {for (final log in logList) log.trackerItemId: log};
        final total = itemList.length;
        final completed = itemList
            .where((i) => logMap[i.id]?.isCompleted ?? false)
            .length;
        final progress = total == 0 ? 0.0 : completed / total;
        final percent = (progress * 100).round();
        final preview = itemList.take(5).toList();

        return PremiumCard(
          accent: tokens.amalAccent,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PremiumRoundIconBadge(
                    icon: Icons.checklist_rounded,
                    accent: tokens.amalAccent,
                    size: AppIconSizes.badge,
                    iconSize: AppIconSizes.md,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.todaysProgress,
                          style: textTheme.titleLarge?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          l10n.amongTotalAmal(total),
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: textTheme.titleLarge?.copyWith(
                      color: tokens.amalAccent,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumProgressBar(
                progress: progress,
                accent: tokens.amalAccent,
                height: 8,
              ),
              if (preview.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                for (var i = 0; i < preview.length; i++) ...[
                  _AmalItemRow(
                    item: preview[i],
                    isCompleted: logMap[preview[i].id]?.isCompleted ?? false,
                    accent: tokens.amalAccent,
                  ),
                  if (i < preview.length - 1)
                    const SizedBox(height: AppSpacing.xs),
                ],
                if (itemList.length > 5) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '+ ${itemList.length - 5} more',
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ] else ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.noDailyAmalItems,
                  style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AmalItemRow extends StatelessWidget {
  const _AmalItemRow({
    required this.item,
    required this.isCompleted,
    required this.accent,
  });

  final TrackerItem item;
  final bool isCompleted;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(
          isCompleted
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: isCompleted ? accent : tokens.textMuted,
          size: AppIconSizes.sm,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            item.title,
            style: textTheme.bodySmall?.copyWith(
              color: isCompleted ? tokens.textSecondary : tokens.textPrimary,
              decoration: isCompleted ? TextDecoration.lineThrough : null,
              decorationColor: tokens.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ─── NEW: Dhikr summary card ──────────────────────────────────────────────────

/// Dhikr progress card showing count/target and completed items.
class TodayDhikrSummaryCard extends StatelessWidget {
  const TodayDhikrSummaryCard({
    required this.items,
    required this.logs,
    super.key,
  });

  final AsyncValue<List<TrackerItem>> items;
  final AsyncValue<List<DhikrLog>> logs;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return items.when(
      loading: () => PremiumLoadingCard(accentColor: tokens.dhikrAccent),
      error: (e, _) => PremiumErrorCard(message: e.toString()),
      data: (itemList) {
        final logList = logs.asData?.value ?? [];
        final logMap = {for (final log in logList) log.trackerItemId: log};
        final totalCompleted = logList.fold<int>(
          0,
          (sum, log) => sum + log.completedCount,
        );
        final totalTarget = itemList.fold<int>(
          0,
          (sum, item) => sum + dhikrTargetFor(item, logMap[item.id]),
        );
        final completedItems = itemList.where((item) {
          final target = dhikrTargetFor(item, logMap[item.id]);
          final done = logMap[item.id]?.completedCount ?? 0;
          return target > 0 && done >= target;
        }).length;
        final progress = totalTarget == 0
            ? 0.0
            : (totalCompleted / totalTarget).clamp(0.0, 1.0);
        final percent = (progress * 100).round();

        return PremiumCard(
          accent: tokens.dhikrAccent,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PremiumRoundIconBadge(
                    icon: Icons.repeat_rounded,
                    accent: tokens.dhikrAccent,
                    size: AppIconSizes.badge,
                    iconSize: AppIconSizes.md,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.dhikrProgress,
                          style: textTheme.titleLarge?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          l10n.totalDhikrToday,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: textTheme.titleLarge?.copyWith(
                      color: tokens.dhikrAccent,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumProgressBar(
                progress: progress,
                accent: tokens.dhikrAccent,
                height: 8,
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  PremiumMetricChip(
                    icon: Icons.check_circle_outline_rounded,
                    label: l10n.completed,
                    value: '$completedItems/${itemList.length}',
                    accent: tokens.dhikrAccent,
                  ),
                  PremiumMetricChip(
                    icon: Icons.tag_rounded,
                    label: l10n.targetCount,
                    value: totalTarget == 0
                        ? l10n.noTarget
                        : '$totalCompleted/$totalTarget',
                    accent: tokens.dhikrAccent,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── NEW: Secondary sections grid ────────────────────────────────────────────

/// 2-column compact grid for secondary sections (Reading, Dua, Reflection).
class TodaySecondaryGrid extends StatelessWidget {
  const TodaySecondaryGrid({
    required this.readingCategories,
    required this.duaCategories,
    required this.reflectionCategories,
    super.key,
  });

  final AsyncValue<List<TrackerCategory>> readingCategories;
  final AsyncValue<List<DuaCategory>> duaCategories;
  final AsyncValue<List<TrackerCategory>> reflectionCategories;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final readingCount = readingCategories.asData?.value.length;
    final reflectionCount = reflectionCategories.asData?.value.length;
    final duaCount = duaCategories.asData?.value.length;

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _SecondaryCard(
                icon: Icons.auto_stories_outlined,
                label: l10n.reading,
                subtitle: l10n.readingSubtitle,
                accent: tokens.readingAccent,
                countLabel: readingCount != null
                    ? '$readingCount groups'
                    : null,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _SecondaryCard(
                icon: Icons.menu_book_outlined,
                label: l10n.dua,
                subtitle: l10n.duaSubtitle,
                accent: tokens.duaAccent,
                countLabel: duaCount != null ? '$duaCount categories' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _SecondaryCard(
                icon: Icons.shield_outlined,
                label: l10n.reflection,
                subtitle: l10n.reflectionSubtitle,
                accent: tokens.reflectionAccent,
                countLabel: reflectionCount != null
                    ? '$reflectionCount groups'
                    : null,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            const Expanded(child: SizedBox.shrink()),
          ],
        ),
      ],
    );
  }
}

class _SecondaryCard extends StatelessWidget {
  const _SecondaryCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.accent,
    this.countLabel,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color accent;
  final String? countLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;

    return PremiumCard(
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumRoundIconBadge(
            icon: icon,
            accent: accent,
            size: AppIconSizes.action,
            iconSize: AppIconSizes.md,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: AppLineHeights.compact,
              fontSize: 11,
            ),
          ),
          if (countLabel != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              countLabel!,
              style: textTheme.labelSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── NEW: Motivational insight card ──────────────────────────────────────────

/// Daily rotating Islamic quote / motivation card.
class TodayInsightCard extends StatelessWidget {
  const TodayInsightCard({super.key});

  static const _quotes = [
    ['Verily, with hardship comes ease.', 'Quran 94:5'],
    [
      'The best of deeds are those done consistently, even if small.',
      'Hadith — Bukhari & Muslim',
    ],
    [
      'Whoever is consistent in remembering Allah, Allah will keep him firm.',
      'Ibn al-Qayyim',
    ],
    [
      'Do not belittle any good deed, even meeting your brother with a cheerful face.',
      'Hadith — Muslim',
    ],
    [
      'Whoever prays the dawn prayer is under the protection of Allah.',
      'Hadith — Muslim',
    ],
    ['Make things easy, do not make them difficult.', 'Hadith — Bukhari'],
    ['Keep to the middle path — it is closest to the truth.', 'Ibn al-Qayyim'],
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final quote = _quotes[DateTime.now().day % _quotes.length];

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.format_quote_rounded,
            color: tokens.reportsAccent,
            size: AppIconSizes.lg,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quote[0],
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                    height: AppLineHeights.comfortable,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  quote[1],
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.reportsAccent,
                    fontWeight: FontWeight.w700,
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

// ─── Private helpers ──────────────────────────────────────────────────────────

double _overallProgress({
  required AsyncValue<List<PrayerLog>> prayerLogs,
  required AsyncValue<List<TrackerItem>> amalItems,
  required AsyncValue<List<DailyAmalLog>> amalLogs,
  required AsyncValue<List<TrackerItem>> dhikrItems,
  required AsyncValue<List<DhikrLog>> dhikrLogs,
}) {
  final progresses = <double>[];

  final prayers = prayerLogs.asData?.value;
  if (prayers != null && prayers.isNotEmpty) {
    final done = prayers.where(isPrayerCompleted).length;
    progresses.add(done / prayers.length);
  }

  final itemList = amalItems.asData?.value;
  final logList = amalLogs.asData?.value;
  if (itemList != null && itemList.isNotEmpty && logList != null) {
    final logMap = {for (final l in logList) l.trackerItemId: l};
    final done = itemList
        .where((i) => logMap[i.id]?.isCompleted ?? false)
        .length;
    progresses.add(done / itemList.length);
  }

  final dItems = dhikrItems.asData?.value;
  final dLogs = dhikrLogs.asData?.value;
  if (dItems != null && dItems.isNotEmpty && dLogs != null) {
    final logMap = {for (final l in dLogs) l.trackerItemId: l};
    final totalCompleted = dLogs.fold<int>(0, (s, l) => s + l.completedCount);
    final totalTarget = dItems.fold<int>(
      0,
      (s, item) => s + dhikrTargetFor(item, logMap[item.id]),
    );
    if (totalTarget > 0) {
      progresses.add((totalCompleted / totalTarget).clamp(0.0, 1.0));
    }
  }

  if (progresses.isEmpty) return 0.0;
  return progresses.fold(0.0, (a, b) => a + b) / progresses.length;
}

String _prayerNameLabel(AppLocalizations l10n, String name) {
  return switch (name) {
    'fajr' => l10n.fajr,
    'dhuhr' => l10n.dhuhr,
    'asr' => l10n.asr,
    'maghrib' => l10n.maghrib,
    'isha' => l10n.isha,
    _ => name,
  };
}

String _fardStatusLabel(AppLocalizations l10n, String status) {
  return switch (status) {
    'not_marked' => l10n.pending,
    'prayed' => l10n.prayed,
    'kaza' => l10n.kaza,
    'missed' => l10n.missed,
    'excused' => l10n.excused,
    _ => status,
  };
}
