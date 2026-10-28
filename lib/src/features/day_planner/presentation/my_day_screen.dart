import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_formatter.dart';
import '../../../core/utils/tracker_edit_date_policy.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../home/presentation/models/app_section.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../routines/presentation/providers/routine_items_provider.dart';
import '../data/day_planner_repository.dart';
import '../domain/day_plan.dart';
import '../domain/plan_block_time.dart';
import 'planner_visuals.dart';
import 'providers/day_planner_providers.dart';
import 'sheets/block_editor_sheet.dart';

/// The "My Day" tab: today's (or another day's) blocks around the prayers.
class MyDayScreen extends ConsumerWidget {
  const MyDayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final day = ref.watch(plannerShownDayProvider);
    final today = ref.watch(todayDateProvider);
    final viewAsync = ref.watch(plannerDayViewProvider(day));
    final rules = ref.watch(plannerRulesProvider).value ?? const [];
    final accent = AppSection.myDay.accentColor(tokens);

    return PremiumPageScaffold(
      onRefresh: () async {
        ref.invalidate(plannerDayViewProvider(day));
      },
      floatingActionButton: IamFloatingAddButton(
        section: AppSection.myDay,
        tooltip: l10n.plannerAddBlock,
        onPressed: () => showBlockEditorSheet(context, day: day),
      ),
      floatingActionButtonLocation: const OffsetFabLocation(),
      children: [
        PremiumScreenHeader(
          title: l10n.myDay,
          subtitle: l10n.myDaySubtitle,
          icon: AppSection.myDay.selectedIcon,
          accent: accent,
        ),
        const SizedBox(height: AppSpacing.lg),
        _DaySwitcher(day: day, today: today),
        const SizedBox(height: AppSpacing.lg),
        viewAsync.when(
          data: (view) => _DayBody(
            view: view,
            isToday: day == today,
            today: today,
            hasRules: rules.isNotEmpty,
          ),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: accent),
        ),
      ],
    );
  }
}

class _DaySwitcher extends ConsumerWidget {
  const _DaySwitcher({required this.day, required this.today});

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

/// One row of the timeline: a prayer or a block.
sealed class _Entry {
  const _Entry(this.start);
  final int start;
}

class _PrayerEntry extends _Entry {
  _PrayerEntry(this.spot) : super(spot.span.start);
  final PrayerSpot spot;
}

class _BlockEntry extends _Entry {
  _BlockEntry(this.block) : super(block.span.start);
  final PlannedBlock block;
}

class _NowEntry extends _Entry {
  const _NowEntry(super.start);
}

class _DayBody extends ConsumerWidget {
  const _DayBody({
    required this.view,
    required this.isToday,
    required this.today,
    required this.hasRules,
  });

  final PlannerDayView view;
  final bool isToday;
  final DateTime today;
  final bool hasRules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final plan = view.plan;
    final statuses =
        ref.watch(plannerStatusesProvider(plan.day)).value ?? const {};
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final routineItems =
        ref.watch(routineItemsProvider).value ??
        const <RoutineSlot, List<TrackerItem>>{};
    final deviceNow = ref.watch(minuteTickerProvider);
    final nowMinute = isToday
        ? plannerMinuteNow(deviceNow, view.timezone)
        : null;
    final running = nowMinute == null ? null : plan.blockAt(nowMinute);

    int rank(_Entry entry) => switch (entry) {
      // At the same minute: prayer, then block, then the "now" line.
      _PrayerEntry() => 0,
      _BlockEntry() => 1,
      _NowEntry() => 2,
    };
    final entries =
        <_Entry>[
          for (final spot in plan.prayers) _PrayerEntry(spot),
          for (final block in plan.blocks) _BlockEntry(block),
          if (nowMinute != null) _NowEntry(nowMinute),
        ]..sort((a, b) {
          final byStart = a.start.compareTo(b.start);
          if (byStart != 0) return byStart;
          return rank(a).compareTo(rank(b));
        });
    bool isPast(int end) => nowMinute != null && end <= nowMinute;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (view.estimated) ...[
          PremiumInfoStrip(
            icon: Icons.location_off_outlined,
            accent: tokens.warningColor,
            child: Text(
              l10n.plannerNoLocation,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (running != null && nowMinute != null) ...[
          _NowCard(
            block: running,
            look: plannerCategoryLook(
              l10n,
              tokens,
              custom,
              running.rule.category,
            ),
            minutesLeft: running.span.end - nowMinute,
            onTap: () => showBlockEditorSheet(
              context,
              day: plan.day,
              initial: running.rule,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (!hasRules) ...[
          PremiumEmptyState(
            icon: AppSection.myDay.selectedIcon,
            title: l10n.plannerEmptyTitle,
            body: l10n.plannerEmptyBody,
            accentColor: AppSection.myDay.accentColor(tokens),
            action: PremiumPillButton(
              label: l10n.plannerAddBlock,
              leadingIcon: Icons.add_rounded,
              accentColor: AppSection.myDay.accentColor(tokens),
              onPressed: () => showBlockEditorSheet(context, day: plan.day),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        PremiumSectionTitle(label: l10n.plannerTimeline),
        const SizedBox(height: AppSpacing.sm),
        for (final entry in entries) ...[
          switch (entry) {
            _PrayerEntry(:final spot) => _Dimmed(
              dimmed: isPast(spot.span.end),
              child: _PrayerRow(
                spot: spot,
                routineItems: _routineItemsFor(spot.prayer, routineItems),
              ),
            ),
            _NowEntry(:final start) => _NowLine(minute: start),
            _BlockEntry(:final block) => _Dimmed(
              dimmed: isPast(block.span.end),
              child: _BlockCard(
                block: block,
                look: plannerCategoryLook(
                  l10n,
                  tokens,
                  custom,
                  block.rule.category,
                ),
                state:
                    statuses[DayPlannerRepository.statusKey(
                      block.rule.id,
                      block.statusDay,
                    )],
                running: identical(block, running),
                canMark: TrackerEditDatePolicy.canEdit(
                  block.statusDay,
                  now: DateTime.now(),
                ),
                onTap: () => showBlockEditorSheet(
                  context,
                  day: plan.day,
                  initial: block.rule,
                ),
              ),
            ),
          },
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  static List<TrackerItem> _routineItemsFor(
    String prayer,
    Map<RoutineSlot, List<TrackerItem>> items,
  ) {
    final slots = switch (prayer) {
      'fajr' => [RoutineSlot.tahajjud, RoutineSlot.afterFajr],
      'dhuhr' || 'jumuah' => [RoutineSlot.afterDhuhr],
      'asr' => [RoutineSlot.afterAsr],
      'maghrib' => [RoutineSlot.afterMaghrib],
      'isha' => [RoutineSlot.afterIsha, RoutineSlot.beforeSleep],
      _ => const <RoutineSlot>[],
    };
    return [for (final slot in slots) ...?items[slot]];
  }
}

class _Dimmed extends StatelessWidget {
  const _Dimmed({required this.dimmed, required this.child});

  final bool dimmed;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      dimmed ? Opacity(opacity: 0.55, child: child) : child;
}

/// The current time on today's timeline.
class _NowLine extends StatelessWidget {
  const _NowLine({required this.minute});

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

class _NowCard extends StatelessWidget {
  const _NowCard({
    required this.block,
    required this.look,
    required this.minutesLeft,
    required this.onTap,
  });

  final PlannedBlock block;
  final PlannerCategoryLook look;
  final int minutesLeft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final total = block.span.durationMinutes;
    final progress = total <= 0
        ? 0.0
        : ((total - minutesLeft) / total).clamp(0.0, 1.0);

    return PremiumCard(
      accent: look.color,
      glow: true,
      selected: true,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(icon: look.icon, accent: look.color),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.plannerNowRunning,
                      style: textTheme.labelMedium?.copyWith(
                        color: look.color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      block.rule.title,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                l10n.plannerLeft(plannerDuration(l10n, minutesLeft)),
                style: textTheme.labelLarge?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          PremiumProgressBar(progress: progress, color: look.color),
        ],
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({required this.spot, required this.routineItems});

  final PrayerSpot spot;
  final List<TrackerItem> routineItems;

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
                if (routineItems.isNotEmpty)
                  Text(
                    l10n.plannerRoutineAmal(
                      routineItems.map((item) => item.title).join(', '),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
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

class _BlockCard extends ConsumerWidget {
  const _BlockCard({
    required this.block,
    required this.look,
    required this.state,
    required this.running,
    required this.canMark,
    required this.onTap,
  });

  final PlannedBlock block;
  final PlannerCategoryLook look;
  final BlockDayState? state;
  final bool running;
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
                    block.rule.title,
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
              _StatusButton(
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

class _StatusButton extends StatelessWidget {
  const _StatusButton({
    required this.state,
    required this.color,
    required this.onSelected,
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
          final picked = await showModalBottomSheet<_StatusPick>(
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
