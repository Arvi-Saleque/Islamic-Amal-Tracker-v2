import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/day_planner_repository.dart';
import '../../domain/day_plan.dart';
import '../../domain/plan_block_time.dart';
import '../../domain/plan_templates.dart';
import '../planner_visuals.dart';
import '../providers/day_planner_providers.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

// Parts of the day timeline (moved from the My Day screen, which merged
// into the routine page in flow step 3b).

/// Moves the shown day (`plannerSelectedDayProvider`).
class PlannerDaySwitcher extends ConsumerWidget {
  const PlannerDaySwitcher({required this.day, required this.today, super.key});

  final DateTime day;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(plannerSelectedDayProvider.notifier);
    final isBangla = l10n.localeName.startsWith('bn');
    final weekday = isBangla
        ? AppDateFormatter.banglaWeekdays[day.weekday % 7]
        : AppDateFormatter.formatGregorianWeekday(day);
    final date = isBangla
        ? '${AppDateFormatter.toBengaliDigits(day.day)} '
              '${AppDateFormatter.banglaGregorianMonths[day.month - 1]}'
        : '${day.day} ${AppDateFormatter.formatGregorianMonth(day)}';
    final isToday = day == today;

    return PremiumDateSwitcher(
      label: isToday ? l10n.today : weekday,
      sublabel: isToday ? '$weekday, $date' : date,
      previousTooltip: l10n.previousDay,
      nextTooltip: l10n.nextDay,
      onPrevious: () =>
          controller.show(DateTime(day.year, day.month, day.day - 1)),
      onNext: () => controller.show(DateTime(day.year, day.month, day.day + 1)),
      showTodayButton: !isToday,
      todayLabel: l10n.goToToday,
      onToday: () => controller.show(null),
    );
  }
}

class PlannerDimmed extends StatelessWidget {
  const PlannerDimmed({required this.dimmed, required this.child, super.key});

  final bool dimmed;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      dimmed ? Opacity(opacity: 0.55, child: child) : child;
}

/// The current time on today's timeline.
class PlannerNowLine extends StatelessWidget {
  const PlannerNowLine({required this.minute, super.key});

  final int minute;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final color = tokens.primaryAccent;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        Expanded(child: Container(height: 2, color: color)),
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: Text(
            l10n.plannerNowAt(plannerClock(minute, l10n.localeName)),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class PlannerPrayerRow extends StatelessWidget {
  const PlannerPrayerRow({required this.spot, super.key});

  final PrayerSpot spot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final color = tokens.prayer;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              plannerClock(spot.span.start, l10n.localeName),
              style: textTheme.labelLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Icon(Icons.mosque_rounded, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plannerPrayerName(l10n, spot.prayer),
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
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

class PlannerBlockCard extends ConsumerWidget {
  const PlannerBlockCard({
    required this.block,
    required this.look,
    required this.state,
    required this.running,
    required this.canMark,
    required this.onTap,
    this.hasReminder = false,
    super.key,
  });

  final PlannedBlock block;
  final PlannerCategoryLook look;
  final BlockDayState? state;
  final bool running;
  final bool hasReminder;
  final bool canMark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = l10n.localeName;
    final span = block.span;
    final endText = span.end > 1440
        ? '${plannerClock(span.end, locale)}+'
        : plannerClock(span.end, locale);

    return PremiumCard(
      accent: look.color,
      selected: running,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 64,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plannerClock(span.start, locale),
                    style: textTheme.labelLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    endText,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 4,
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              decoration: BoxDecoration(
                color: look.color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    planBlockTitleFor(block.rule.title, locale),
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      decoration: state == BlockDayState.skipped
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(look.icon, size: 14, color: look.color),
                          const SizedBox(width: 4),
                          Text(
                            look.name,
                            style: textTheme.bodySmall?.copyWith(
                              color: look.color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        plannerDuration(l10n, span.durationMinutes),
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                      if (hasReminder)
                        Icon(
                          Icons.notifications_active_rounded,
                          size: 14,
                          color: tokens.textSecondary,
                        ),
                      if (block.carriedOver)
                        Text(
                          l10n.plannerFromLastNight,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                    ],
                  ),
                  if (block.overlappingPrayers.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        l10n.plannerOverlapWarning(
                          block.overlappingPrayers
                              .map((p) => plannerPrayerName(l10n, p))
                              .join(', '),
                        ),
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.warningColor,
                        ),
                      ),
                    ),
                  if (block.rule.note != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        block.rule.note!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (canMark)
              PlannerStatusButton(
                state: state,
                color: look.color,
                onSelected: (value) => ref
                    .read(dayPlannerRepositoryProvider)
                    .setStatus(block.rule.id, block.statusDay, value),
              ),
          ],
        ),
      ),
    );
  }
}

class PlannerStatusButton extends StatelessWidget {
  const PlannerStatusButton({
    required this.state,
    required this.color,
    required this.onSelected,
    super.key,
  });

  final BlockDayState? state;
  final Color color;
  final ValueChanged<BlockDayState?> onSelected;

  static IconData iconFor(BlockDayState? state) => switch (state) {
    BlockDayState.done => Icons.check_circle_rounded,
    BlockDayState.partial => Icons.timelapse_rounded,
    BlockDayState.skipped => Icons.cancel_rounded,
    null => Icons.radio_button_unchecked_rounded,
  };

  static String labelFor(AppLocalizations l10n, BlockDayState state) =>
      switch (state) {
        BlockDayState.done => l10n.plannerStatusDone,
        BlockDayState.partial => l10n.plannerStatusPartial,
        BlockDayState.skipped => l10n.plannerStatusSkipped,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final iconColor = switch (state) {
      BlockDayState.done => tokens.success,
      BlockDayState.partial => tokens.warning,
      BlockDayState.skipped => tokens.dangerColor,
      null => tokens.textMuted,
    };

    return Center(
      child: IconButton(
        tooltip: state == null ? null : labelFor(l10n, state!),
        icon: Icon(iconFor(state), color: iconColor, size: 28),
        onPressed: () async {
          final picked = await showAppBottomSheet<_StatusPick>(
            context: context,
            useRootNavigator: true,
            builder: (sheetContext) => PremiumBottomSheet(
              children: [
                for (final option in BlockDayState.values)
                  ListTile(
                    leading: Icon(iconFor(option), color: color),
                    title: Text(labelFor(l10n, option)),
                    selected: option == state,
                    onTap: () =>
                        Navigator.of(sheetContext).pop(_StatusPick(option)),
                  ),
                if (state != null)
                  ListTile(
                    leading: const Icon(Icons.undo_rounded),
                    title: Text(l10n.plannerStatusClear),
                    onTap: () =>
                        Navigator.of(sheetContext).pop(const _StatusPick(null)),
                  ),
              ],
            ),
          );
          if (picked != null) onSelected(picked.state);
        },
      ),
    );
  }
}

class _StatusPick {
  const _StatusPick(this.state);
  final BlockDayState? state;
}
