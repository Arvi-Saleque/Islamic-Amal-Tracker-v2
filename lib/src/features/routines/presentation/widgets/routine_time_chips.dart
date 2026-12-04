import 'package:flutter/material.dart';

import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../day_planner/domain/plan_templates.dart';
import '../../../day_planner/presentation/planner_visuals.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../models/routine_item_progress.dart';
import 'routine_helpers.dart';

/// The row of time chips on the Today tab: one chip per routine time of the
/// day (its done count, or its start), then "whole day". The picked chip is
/// filled; the running one has a dot and "now".
class RoutineTimeChips extends StatefulWidget {
  const RoutineTimeChips({
    required this.view,
    required this.summaryMap,
    this.previousSummaryMap = const {},
    required this.selectedChipId,
    required this.runningChipId,
    required this.isToday,
    required this.onSelected,
    super.key,
  });

  final RoutineDayView view;
  final Map<RoutineTimeKey, RoutineSlotSummary> summaryMap;

  /// The day before's progress, for a time carried over past midnight
  /// (routine review #7).
  final Map<RoutineTimeKey, RoutineSlotSummary> previousSummaryMap;

  /// The chip shown now ([routineWholeDayChipId] for the whole day).
  final String selectedChipId;
  final String? runningChipId;
  final bool isToday;
  final ValueChanged<String> onSelected;

  @override
  State<RoutineTimeChips> createState() => _RoutineTimeChipsState();
}

class _RoutineTimeChipsState extends State<RoutineTimeChips> {
  final _keys = <String, GlobalKey>{};

  GlobalKey _keyFor(String id) => _keys.putIfAbsent(id, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    _revealSelected(animate: false);
  }

  @override
  void didUpdateWidget(RoutineTimeChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedChipId != widget.selectedChipId) _revealSelected();
  }

  /// Scrolls the picked chip into the middle of the row.
  void _revealSelected({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chipContext = _keys[widget.selectedChipId]?.currentContext;
      if (!mounted || chipContext == null) return;
      Scrollable.ensureVisible(
        chipContext,
        alignment: 0.5,
        duration: animate ? const Duration(milliseconds: 250) : Duration.zero,
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    String digits(int value) =>
        AppTimeFormatter.localizeDigits(value.toString(), locale);

    final chips = <Widget>[];
    for (final block in widget.view.plan.blocks) {
      final id = routineChipId(block);
      final time = widget.view.timeOf(block);
      final summaries = block.carriedOver
          ? widget.previousSummaryMap
          : widget.summaryMap;
      final summary = time == null ? null : summaries[time.key];
      final total = summary?.totalCount ?? 0;
      final done = summary?.completedCount ?? 0;
      final running = id == widget.runningChipId;
      final name = time == null
          ? planBlockTitleFor(block.rule.title, l10n.localeName)
          : routineTimeName(l10n, time);
      final counts = widget.isToday && total > 0;
      final allDone = counts && done >= total;
      final detail = [
        if (counts)
          '${allDone ? '✓ ' : ''}${digits(done)}/${digits(total)}'
        else
          plannerClock(block.span.start % 1440, locale),
        if (running) l10n.routineChipNow,
      ].join(' · ');
      chips.add(
        _TimeChip(
          key: _keyFor(id),
          title: block.carriedOver
              ? '$name (${l10n.routineChipLastNight})'
              : name,
          detail: detail,
          selected: id == widget.selectedChipId,
          running: running,
          done: allDone,
          onTap: () => widget.onSelected(id),
        ),
      );
    }
    chips.add(
      _TimeChip(
        key: _keyFor(routineWholeDayChipId),
        title: l10n.routineChipWholeDay,
        detail: l10n.routineChipWholeDayDetail,
        icon: Icons.view_agenda_outlined,
        selected: widget.selectedChipId == routineWholeDayChipId,
        running: false,
        done: false,
        onTap: () => widget.onSelected(routineWholeDayChipId),
      ),
    );

    // A row, not a fixed-height list: the chips grow with the text size.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      // Same height for every chip, the tallest one's.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < chips.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              chips[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.title,
    required this.detail,
    required this.selected,
    required this.running,
    required this.done,
    required this.onTap,
    this.icon,
    super.key,
  });

  final String title;
  final String detail;
  final bool selected;
  final bool running;
  final bool done;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;
    final onAccent = Theme.of(context).colorScheme.onPrimary;
    final radius = BorderRadius.circular(16);
    final foreground = selected ? onAccent : tokens.textPrimary;
    final secondary = selected
        ? onAccent.withValues(alpha: 0.85)
        : (done ? tokens.successColor : tokens.textSecondary);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? accent : tokens.cardBackground,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(minWidth: 72, minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected
                    ? accent
                    : running
                    ? accent.withValues(alpha: 0.7)
                    : tokens.borderColor,
                width: running && !selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (running) ...[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: selected ? onAccent : tokens.successColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                    ],
                    if (icon != null) ...[
                      Icon(icon, size: 15, color: foreground),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      title,
                      maxLines: 1,
                      style: textTheme.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  maxLines: 1,
                  style: textTheme.labelSmall?.copyWith(color: secondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
