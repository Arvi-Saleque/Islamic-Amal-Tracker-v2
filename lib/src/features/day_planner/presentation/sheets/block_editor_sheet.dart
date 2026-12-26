import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/platform/app_platform.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../routine_times/data/routine_times_repository.dart';
import '../../../routine_times/domain/routine_time.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../../../routines/presentation/widgets/routine_helpers.dart';
import '../../data/day_planner_repository.dart';
import '../../domain/block_reminder_time.dart';
import '../../domain/day_plan.dart';
import '../../domain/life_category.dart';
import '../../domain/plan_block_time.dart';
import '../block_reminders.dart';
import '../planner_visuals.dart';
import '../providers/day_planner_providers.dart';
import '../../../strict/presentation/focus_lock_screen.dart';
import 'category_editor_dialog.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

/// Opens the block editor. [initial] null adds a new block; [day] is the
/// day shown on the screen (used for the preview and one-off blocks).
/// With [builtin], it edits that built-in routine time's window and days
/// ([initial] is its current rule): no title, category, note or reminder,
/// and "Back to default" instead of delete.
Future<void> showBlockEditorSheet(
  BuildContext context, {
  required DateTime day,
  PlanBlockRule? initial,
  RoutineSlot? builtin,
}) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) =>
        BlockEditorSheet(day: day, initial: initial, builtin: builtin),
  );
}

enum _RepeatMode { everyDay, exceptFriday, pickDays, once }

class BlockEditorSheet extends ConsumerStatefulWidget {
  const BlockEditorSheet({
    required this.day,
    this.initial,
    this.builtin,
    super.key,
  }) : assert(builtin == null || initial != null);

  final DateTime day;
  final PlanBlockRule? initial;

  /// Set when editing a built-in routine time.
  final RoutineSlot? builtin;

  @override
  ConsumerState<BlockEditorSheet> createState() => _BlockEditorSheetState();
}

class _BlockEditorSheetState extends ConsumerState<BlockEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.initial?.title ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.initial?.note ?? '',
  );
  late String _category =
      widget.initial?.category ?? LifeCategoryDefault.study.key;
  late PlanTimePoint _start =
      widget.initial?.start ??
      const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 9 * 60);
  late PlanTimePoint _end =
      widget.initial?.end ??
      const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 10 * 60);
  late _RepeatMode _mode = _modeOf(widget.initial?.repeat);
  late Set<int> _days = {
    ...widget.initial?.repeat.weekdays ?? PlanRepeat.everyDay,
  };
  late DateTime _onceDate = widget.initial?.repeat.onDate ?? widget.day;
  bool _saving = false;
  String? _daysError;

  bool get _isBuiltin => widget.builtin != null;

  static _RepeatMode _modeOf(PlanRepeat? repeat) {
    if (repeat == null) return _RepeatMode.everyDay;
    if (repeat.onDate != null) return _RepeatMode.once;
    if (repeat.weekdays.length == 7) return _RepeatMode.everyDay;
    if (repeat.weekdays.length == 6 &&
        !repeat.weekdays.contains(DateTime.friday)) {
      return _RepeatMode.exceptFriday;
    }
    return _RepeatMode.pickDays;
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  PlanRepeat get _repeat => switch (_mode) {
    _RepeatMode.everyDay => const PlanRepeat(),
    _RepeatMode.exceptFriday => const PlanRepeat(
      weekdays: PlanRepeat.exceptFriday,
    ),
    _RepeatMode.pickDays => PlanRepeat(weekdays: _days),
    _RepeatMode.once => PlanRepeat(onDate: _onceDate),
  };

  PlanBlockRule _draft(String id) => PlanBlockRule(
    id: id,
    title: _title.text.trim(),
    note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    category: _category,
    start: _start,
    end: _end,
    repeat: _repeat,
    sortOrder: widget.initial?.sortOrder ?? 0,
  );

  /// Saves the block. With [thenRemind] (a new block) the reminder sheet
  /// opens for it right after.
  Future<void> _save({bool thenRemind = false}) async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    if (_mode == _RepeatMode.pickDays && _days.isEmpty) {
      setState(
        () =>
            _daysError = AppLocalizations.of(context).plannerPickAtLeastOneDay,
      );
      return;
    }
    setState(() => _saving = true);
    final slot = widget.builtin;
    if (slot != null) {
      final title = routineSlotLabel(AppLocalizations.of(context), slot);
      await ref
          .read(routineTimesRepositoryProvider)
          .pinBuiltin(
            slot,
            title: title,
            start: _start,
            end: _end,
            repeat: _repeat,
          );
      await _followBuiltinReminder(_start, _end, _repeat, title);
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final id = await ref
        .read(dayPlannerRepositoryProvider)
        .saveBlock(
          id: widget.initial?.id,
          title: _title.text,
          note: _note.text,
          category: _category,
          start: _start,
          end: _end,
          repeat: _repeat,
        );
    final saved = _draft(id);
    final before = widget.initial;
    if (before != null) {
      await followBlockReminder(ref, before: before, after: saved);
    }
    if (!mounted) return;
    final accent = context.tokens.primaryAccent;
    final navigator = Navigator.of(context);
    navigator.pop();
    if (thenRemind) {
      await showBlockReminderSheet(
        navigator.context,
        block: saved,
        accent: accent,
      );
    }
  }

  /// Deletes an own time after asking. Its items are not deleted: they
  /// leave the time (to "any time" when it was their only time).
  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final initial = widget.initial!;
    final key = RoutineTimeKey.custom(initial.remoteId ?? initial.id);
    final items = await ref.read(routineItemsByTimeProvider.future);
    final count = items[key]?.length ?? 0;
    if (!mounted) return;
    final confirmed = await showPremiumConfirmDialog(
      context: context,
      title: l10n.plannerDeleteTitle,
      content: count == 0
          ? l10n.plannerDeleteBody
          : l10n.routineDeleteTimeItemsMove(
              AppTimeFormatter.localizeDigits('$count', l10n.localeName),
            ),
      cancelText: l10n.cancel,
      confirmText: l10n.delete,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    await removeBlockReminder(ref, initial.id);
    await ref.read(routineTimesRepositoryProvider).deleteCustomTime(initial.id);
    if (mounted) Navigator.of(context).pop();
  }

  /// A built-in time back to its default window and days (it stays in the
  /// routine).
  Future<void> _resetBuiltin() async {
    final slot = widget.builtin!;
    final title = routineSlotLabel(AppLocalizations.of(context), slot);
    setState(() => _saving = true);
    await ref
        .read(routineTimesRepositoryProvider)
        .pinBuiltin(slot, title: title);
    final base = builtinRoutineTimeDefaults[slot]!;
    await _followBuiltinReminder(base.start, base.end, base.repeat, title);
    if (mounted) Navigator.of(context).pop();
  }

  /// Moves a built-in time's reminder with its new start (like a block's).
  Future<void> _followBuiltinReminder(
    PlanTimePoint start,
    PlanTimePoint end,
    PlanRepeat repeat,
    String title,
  ) {
    final before = widget.initial!;
    return followBlockReminder(
      ref,
      before: before,
      after: PlanBlockRule(
        id: before.id,
        title: title,
        category: before.category,
        start: start,
        end: end,
        repeat: repeat,
        builtinKey: before.builtinKey,
      ),
      title: title,
    );
  }

  Future<void> _addCategory() async {
    final id = await showPlannerCategoryEditor(context);
    if (id != null && mounted) setState(() => _category = id);
  }

  Future<void> _editCategory(LifeCategory category) async {
    await showPlannerCategoryEditor(context, existing: category);
    if (!mounted) return;
    final all = ref.read(plannerCustomCategoriesProvider).value ?? const [];
    final stillActive = all.any((c) => c.id == category.id && !c.isArchived);
    if (!stillActive && _category == category.id) {
      setState(() => _category = LifeCategoryDefault.study.key);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final looks = plannerCategoryLooks(l10n, tokens, custom);
    // Controls follow the theme accent, like every other sheet in the app.
    final accent = tokens.primaryAccent;

    final day = widget.day;
    final next = DateTime(day.year, day.month, day.day + 1);
    final today = ref.watch(plannerPrayerDayProvider(day)).value;
    final tomorrow = ref.watch(plannerPrayerDayProvider(next)).value;
    final prayers = today?.minutes ?? PrayerMinutes.fallback;

    Widget sectionLabel(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(
        text,
        style: textTheme.labelLarge?.copyWith(
          color: tokens.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                switch (widget.builtin) {
                  final RoutineSlot slot => l10n.routineEditTimeTitle(
                    routineSlotLabel(l10n, slot),
                  ),
                  null when widget.initial == null => l10n.plannerAddBlock,
                  null => l10n.plannerEditBlock,
                },
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (!_isBuiltin) ...[
                PremiumTextField(
                  controller: _title,
                  labelText: l10n.plannerBlockTitle,
                  hintText: l10n.plannerBlockTitleHint,
                  autofocus: widget.initial == null,
                  textInputAction: TextInputAction.next,
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? l10n.plannerBlockTitleRequired
                      : null,
                ),
                sectionLabel(l10n.plannerCategory),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final look in looks)
                      GestureDetector(
                        onLongPress: look.isCustom
                            ? () => _editCategory(
                                custom.firstWhere((c) => c.id == look.key),
                              )
                            : null,
                        child: PremiumSelectablePill(
                          label: look.name,
                          icon: look.icon,
                          selected: look.key == _category,
                          filledWhenSelected: true,
                          onTap: () => setState(() => _category = look.key),
                        ),
                      ),
                    PremiumSelectablePill(
                      label: l10n.plannerNewCategory,
                      icon: Icons.add_rounded,
                      selected: false,
                      onTap: _addCategory,
                    ),
                  ],
                ),
              ],
              sectionLabel(l10n.plannerStart),
              _TimePointEditor(
                point: _start,
                prayers: prayers,
                accent: accent,
                allowNightLastThird: widget.builtin == RoutineSlot.tahajjud,
                onChanged: (point) => setState(() => _start = point),
              ),
              sectionLabel(l10n.plannerEnd),
              _TimePointEditor(
                point: _end,
                prayers: prayers,
                accent: accent,
                onChanged: (point) => setState(() => _end = point),
              ),
              const SizedBox(height: AppSpacing.md),
              _Preview(
                start: _start,
                end: _end,
                day: day,
                today: prayers,
                tomorrow: tomorrow?.minutes ?? prayers,
              ),
              sectionLabel(l10n.plannerRepeat),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final (mode, text) in [
                    (_RepeatMode.everyDay, l10n.plannerEveryDay),
                    (_RepeatMode.exceptFriday, l10n.plannerExceptFriday),
                    (_RepeatMode.pickDays, l10n.plannerPickDays),
                    if (!_isBuiltin) (_RepeatMode.once, l10n.plannerOnce),
                  ])
                    PremiumSelectablePill(
                      label: text,
                      accent: accent,
                      selected: _mode == mode,
                      onTap: () => setState(() {
                        _mode = mode;
                        _daysError = null;
                      }),
                    ),
                ],
              ),
              if (_mode == _RepeatMode.pickDays) ...[
                const SizedBox(height: AppSpacing.md),
                _WeekdayPicker(
                  days: _days,
                  accent: accent,
                  onChanged: (days) => setState(() {
                    _days = days;
                    _daysError = null;
                  }),
                ),
                if (_daysError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      _daysError!,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.dangerColor,
                      ),
                    ),
                  ),
              ],
              if (_mode == _RepeatMode.once) ...[
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event_rounded),
                  label: Text(
                    MaterialLocalizations.of(
                      context,
                    ).formatMediumDate(_onceDate),
                  ),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _onceDate,
                      firstDate: DateTime(day.year - 1),
                      lastDate: DateTime(day.year + 2),
                    );
                    if (picked != null) setState(() => _onceDate = picked);
                  },
                ),
              ],
              if (!_isBuiltin) ...[
                // The browser build has no reminders (app_platform.dart).
                if (hasDeviceReminders) ...[
                  sectionLabel(l10n.plannerReminder),
                  _ReminderSection(
                    blockId: widget.initial?.id,
                    draft: () => _draft(widget.initial?.id ?? ''),
                    repeat: _repeat,
                    start: _start,
                    accent: accent,
                    enabled: !_saving,
                    onSaveAndRemind: () => _save(thenRemind: true),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                PremiumTextField(
                  controller: _note,
                  labelText: l10n.plannerNote,
                  minLines: 1,
                  maxLines: 3,
                ),
              ],
              // Phase 5b: lock apps during this time (existing times only).
              if (widget.builtin != null || widget.initial != null) ...[
                const SizedBox(height: AppSpacing.sm),
                FocusLockTimeSwitch(
                  timeKey: switch (widget.builtin) {
                    final slot? => RoutineTimeKey.builtin(slot).value,
                    null => RoutineTimeKey.custom(
                      widget.initial!.remoteId ?? widget.initial!.id,
                    ).value,
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : Navigator.of(context).pop,
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
              if (_isBuiltin) ...[
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: TextButton.icon(
                    onPressed: _saving ? null : _resetBuiltin,
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: Text(l10n.routineResetTime),
                  ),
                ),
              ] else if (widget.initial != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: TextButton.icon(
                    onPressed: _saving ? null : _delete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: tokens.dangerColor,
                    ),
                    label: Text(
                      l10n.delete,
                      style: TextStyle(color: tokens.dangerColor),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TimePointEditor extends StatelessWidget {
  const _TimePointEditor({
    required this.point,
    required this.prayers,
    required this.accent,
    required this.onChanged,
    this.allowNightLastThird = false,
  });

  final PlanTimePoint point;
  final PrayerMinutes prayers;
  final Color accent;
  final ValueChanged<PlanTimePoint> onChanged;

  /// Offers "the night's last third" (Tahajjud's start only).
  final bool allowNightLastThird;

  static const _prayerAnchors = [
    PlanAnchor.fajr,
    PlanAnchor.sunrise,
    PlanAnchor.dhuhr,
    PlanAnchor.asr,
    PlanAnchor.maghrib,
    PlanAnchor.isha,
  ];
  static const _step = 5;
  static const _minOffset = -180;
  static const _maxOffset = 300;

  int get _resolvedMinute {
    final minute = prayers.minuteOf(point);
    return ((minute % 1440) + 1440) % 1440;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final isFixed = point.anchor == PlanAnchor.fixed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PremiumSegmentedControl<bool>(
          value: isFixed,
          accent: accent,
          options: [
            PremiumSegmentedOption(
              value: true,
              label: l10n.plannerFixedTime,
              icon: Icons.schedule_rounded,
            ),
            PremiumSegmentedOption(
              value: false,
              label: l10n.plannerWithPrayer,
              icon: Icons.mosque_rounded,
            ),
          ],
          onChanged: (fixed) {
            if (fixed == isFixed) return;
            onChanged(
              fixed
                  ? PlanTimePoint(
                      anchor: PlanAnchor.fixed,
                      minutes: _resolvedMinute,
                    )
                  : const PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 0),
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        if (isFixed)
          PremiumCard(
            accent: accent,
            onTap: () async {
              final picked = await AppTimePicker.show(
                context: context,
                initialTime: TimeOfDay(
                  hour: point.minutes ~/ 60,
                  minute: point.minutes % 60,
                ),
              );
              if (picked != null) {
                onChanged(
                  PlanTimePoint(
                    anchor: PlanAnchor.fixed,
                    minutes: picked.hour * 60 + picked.minute,
                  ),
                );
              }
            },
            child: Row(
              children: [
                Icon(Icons.access_time_rounded, color: accent),
                const SizedBox(width: AppSpacing.md),
                Text(
                  plannerClock(point.minutes, l10n.localeName),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),
          )
        else ...[
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              if (allowNightLastThird || point.isNightLastThird)
                PremiumSelectablePill(
                  key: const ValueKey('planner-night-last-third'),
                  label: l10n.plannerNightLastThird,
                  accent: accent,
                  dense: true,
                  selected: point.isNightLastThird,
                  onTap: () => onChanged(PlanTimePoint.nightLastThird),
                ),
              for (final anchor in _prayerAnchors)
                PremiumSelectablePill(
                  label: plannerAnchorName(l10n, anchor),
                  accent: accent,
                  dense: true,
                  selected: point.anchor == anchor && !point.isNightLastThird,
                  onTap: () => onChanged(
                    PlanTimePoint(
                      anchor: anchor,
                      // From the last third: Fajr keeps the old default
                      // (an hour before), other prayers start at the
                      // prayer.
                      minutes: !point.isNightLastThird
                          ? point.minutes
                          : anchor == PlanAnchor.fajr
                          ? -60
                          : 0,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: point.isNightLastThird || point.minutes <= _minOffset
                    ? null
                    : () => onChanged(
                        PlanTimePoint(
                          anchor: point.anchor,
                          minutes: point.minutes - _step,
                        ),
                      ),
                icon: const Icon(Icons.remove_rounded),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      plannerPointLabel(l10n, point),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      plannerClock(_resolvedMinute, l10n.localeName),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: point.isNightLastThird || point.minutes >= _maxOffset
                    ? null
                    : () => onChanged(
                        PlanTimePoint(
                          anchor: point.anchor,
                          minutes: point.minutes + _step,
                        ),
                      ),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.start,
    required this.end,
    required this.day,
    required this.today,
    required this.tomorrow,
  });

  final PlanTimePoint start;
  final PlanTimePoint end;
  final DateTime day;
  final PrayerMinutes today;
  final PrayerMinutes tomorrow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = l10n.localeName;
    final span = resolvePlanBlockSpan(
      start: start,
      end: end,
      today: today,
      tomorrow: tomorrow,
    );
    final endText = span.end > 1440
        ? '${plannerClock(span.end, locale)} (${l10n.plannerNextDay})'
        : plannerClock(span.end, locale);
    final range =
        '${plannerClock(span.start, locale)} – $endText · '
        '${plannerDuration(l10n, span.durationMinutes)}';
    final overlap = prayersOverlapping(
      span,
      prayerSpotsFor(today, isFriday: day.weekday == DateTime.friday),
    );
    final dayName = MaterialLocalizations.of(context).formatMediumDate(day);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PremiumInfoStrip(
          icon: Icons.schedule_rounded,
          accent: tokens.primaryAccent,
          child: Text(
            l10n.plannerPreview(dayName, range),
            style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
          ),
        ),
        if (overlap.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: tokens.warningColor,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  l10n.plannerOverlapWarning(
                    overlap.map((p) => plannerPrayerName(l10n, p)).join(', '),
                  ),
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.warningColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _WeekdayPicker extends StatelessWidget {
  const _WeekdayPicker({
    required this.days,
    required this.accent,
    required this.onChanged,
  });

  final Set<int> days;
  final Color accent;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final names = AppLocalizations.of(context).plannerWeekdaysShort.split(',');
    // Saturday first, as the week is counted in Bangladesh.
    const order = [6, 7, 1, 2, 3, 4, 5];
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final weekday in order)
          PremiumSelectablePill(
            label: names[weekday - 1],
            accent: accent,
            dense: true,
            selected: days.contains(weekday),
            onTap: () {
              final next = {...days};
              if (!next.remove(weekday)) next.add(weekday);
              onChanged(next);
            },
          ),
      ],
    );
  }
}

/// The block's reminder: add, change or remove it. A new block is saved
/// first ([onSaveAndRemind]); a one-off block can't have one.
class _ReminderSection extends ConsumerWidget {
  const _ReminderSection({
    required this.blockId,
    required this.draft,
    required this.repeat,
    required this.start,
    required this.accent,
    required this.enabled,
    required this.onSaveAndRemind,
  });

  final String? blockId;

  /// The block as it is in the form right now.
  final PlanBlockRule Function() draft;
  final PlanRepeat repeat;
  final PlanTimePoint start;
  final Color accent;
  final bool enabled;
  final VoidCallback onSaveAndRemind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final note = textTheme.bodySmall?.copyWith(color: tokens.textSecondary);

    if (!blockCanHaveReminder(repeat)) {
      return Text(l10n.plannerReminderNoOnce, style: note);
    }
    final id = blockId;
    final reminder = id == null
        ? null
        : ref.watch(blockReminderProvider(id)).value;

    final Widget control;
    if (id == null) {
      control = OutlinedButton.icon(
        onPressed: enabled ? onSaveAndRemind : null,
        icon: const Icon(Icons.notifications_none_rounded),
        label: Text(l10n.plannerReminderSaveAndAdd),
      );
    } else if (reminder == null) {
      control = OutlinedButton.icon(
        onPressed: enabled
            ? () => showBlockReminderSheet(
                context,
                block: draft(),
                accent: accent,
              )
            : null,
        icon: const Icon(Icons.notifications_none_rounded),
        label: Text(l10n.plannerReminderAdd),
      );
    } else {
      control = PremiumCard(
        accent: accent,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Icon(
              reminder.isEnabled
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_off_outlined,
              color: reminder.isEnabled ? accent : tokens.textMuted,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                [
                  _leadLabel(l10n, reminder),
                  if (!reminder.isEnabled) l10n.plannerReminderOff,
                ].join(' · '),
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.plannerReminderEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: enabled
                  ? () => showBlockReminderSheet(
                      context,
                      block: draft(),
                      accent: accent,
                      reminder: reminder,
                    )
                  : null,
            ),
            IconButton(
              tooltip: l10n.plannerReminderRemove,
              icon: Icon(
                Icons.delete_outline_rounded,
                color: tokens.dangerColor,
              ),
              onPressed: enabled ? () => removeBlockReminder(ref, id) : null,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        control,
        const SizedBox(height: AppSpacing.xs),
        Text(
          [
            l10n.plannerReminderFollows,
            if (start.anchor.isPrayer && repeat.weekdays.length < 7)
              l10n.plannerReminderDailyNote,
          ].join(' '),
          style: note,
        ),
      ],
    );
  }

  String _leadLabel(AppLocalizations l10n, ReminderRule reminder) {
    final time = blockReminderTimeOf(reminder);
    final lead = time == null ? null : blockReminderLead(start, time);
    if (lead == null) return l10n.plannerReminderOwnTime;
    if (lead == 0) return l10n.plannerReminderAtStart;
    final minutes = AppTimeFormatter.localizeDigits(
      '${lead.abs()}',
      l10n.localeName,
    );
    return lead > 0
        ? l10n.plannerReminderBefore(minutes)
        : l10n.plannerReminderAfter(minutes);
  }
}
