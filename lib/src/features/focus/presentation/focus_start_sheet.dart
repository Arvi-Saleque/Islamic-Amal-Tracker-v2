import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../domain/focus_timer.dart';
import 'focus_running_block.dart';
import 'focus_text.dart';
import 'focus_timer_controller.dart';
import 'focus_timer_screen.dart';

const _countdownChoices = [15, 25, 45, 60, 90];

/// Picks how to focus (pomodoro, a set time, stopwatch, or until a routine
/// time ends) and starts the timer. [link] says what the time is for (a
/// task, goal or routine time); without one the user can pick a category.
/// [blockEnd] / [blockName] come from a routine time on the timeline.
Future<void> showFocusStartSheet(
  BuildContext context, {
  FocusLink link = const FocusLink(),
  DateTime? blockEnd,
  String? blockName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) =>
        _FocusStartSheet(link: link, blockEnd: blockEnd, blockName: blockName),
  );
}

class _FocusStartSheet extends ConsumerStatefulWidget {
  const _FocusStartSheet({
    required this.link,
    required this.blockEnd,
    required this.blockName,
  });

  final FocusLink link;
  final DateTime? blockEnd;
  final String? blockName;

  @override
  ConsumerState<_FocusStartSheet> createState() => _FocusStartSheetState();
}

class _FocusStartSheetState extends ConsumerState<_FocusStartSheet> {
  FocusMode _mode = FocusMode.pomodoro;
  int _minutes = 25;
  bool _customMinutes = false;
  PomodoroConfig _pomodoro = const PomodoroConfig();
  String? _category;
  bool _loaded = false;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _category = widget.link.category;
    if (widget.blockEnd != null) _mode = FocusMode.block;
    readFocusChoice().then((choice) {
      if (!mounted) return;
      setState(() {
        _loaded = true;
        if (widget.blockEnd == null) _mode = choice.mode;
        _minutes = choice.minutes;
        _customMinutes = !_countdownChoices.contains(choice.minutes);
        _pomodoro = choice.pomodoro;
      });
    });
  }

  Future<void> _start(
    ({DateTime end, String name})? running, {
    String? timeKey,
    String? timeCategory,
  }) async {
    if (_starting) return;
    setState(() => _starting = true);
    final navigator = Navigator.of(context);
    final blockEnd = widget.blockEnd ?? running?.end;
    var link = widget.link.copyWith(category: _category);
    if (_mode == FocusMode.block &&
        widget.blockEnd == null &&
        running != null &&
        link.label == null) {
      link = FocusLink(
        label: running.name.isEmpty ? null : running.name,
        category: link.category ?? timeCategory,
        goalId: link.goalId,
        taskId: link.taskId,
        timeKey: link.timeKey ?? timeKey,
      );
    }
    await ref
        .read(focusTimerProvider.notifier)
        .start(
          mode: _mode,
          link: link,
          minutes: _minutes,
          blockEnd: blockEnd,
          pomodoro: _pomodoro,
        );
    navigator.pop();
    if (navigator.mounted) await showFocusTimerScreen(navigator.context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final running = ref.watch(focusTimerProvider);
    final nowBlock = widget.blockEnd != null
        ? null
        : ref.watch(focusRunningBlockProvider).value;
    final ({DateTime end, String name})? runningBlock = widget.blockEnd != null
        ? (end: widget.blockEnd!, name: widget.blockName ?? '')
        : nowBlock == null
        ? null
        : (end: nowBlock.end, name: nowBlock.name);
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final looks = plannerCategoryLooks(l10n, tokens, custom);
    final linked = widget.link.goalId != null || widget.link.taskId != null;
    final blockAvailable = runningBlock != null;
    final mode = !blockAvailable && _mode == FocusMode.block
        ? FocusMode.pomodoro
        : _mode;

    Widget label(String text) => Padding(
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.focusStartFocus,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (widget.link.label != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                widget.link.label!,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ],
            if (running != null) ...[
              const SizedBox(height: AppSpacing.md),
              PremiumInfoStrip(
                icon: Icons.info_outline_rounded,
                accent: tokens.warningColor,
                child: Text(l10n.focusAlreadyRunning),
              ),
            ],
            label(l10n.focusModeLabel),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final m in FocusMode.values)
                  if (m != FocusMode.block || blockAvailable)
                    PremiumSelectablePill(
                      label: focusModeName(l10n, m),
                      selected: mode == m,
                      filledWhenSelected: true,
                      onTap: () => setState(() => _mode = m),
                    ),
              ],
            ),
            if (!_loaded) const SizedBox(height: AppSpacing.lg),
            if (mode == FocusMode.countdown) ...[
              label(l10n.focusLength),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final minutes in _countdownChoices)
                    PremiumSelectablePill(
                      label: plannerDuration(l10n, minutes),
                      selected: !_customMinutes && _minutes == minutes,
                      dense: true,
                      onTap: () => setState(() {
                        _customMinutes = false;
                        _minutes = minutes;
                      }),
                    ),
                  PremiumSelectablePill(
                    label: l10n.focusCustom,
                    selected: _customMinutes,
                    dense: true,
                    onTap: () => setState(() => _customMinutes = true),
                  ),
                ],
              ),
              if (_customMinutes)
                FocusStepper(
                  label: l10n.focusMinutesField,
                  value: _minutes,
                  min: 1,
                  max: 600,
                  step: 5,
                  onChanged: (v) => setState(() => _minutes = v),
                ),
            ],
            if (mode == FocusMode.pomodoro) ...[
              label(l10n.focusModePomodoro),
              FocusStepper(
                label: l10n.focusWorkLength,
                value: _pomodoro.workMinutes,
                min: 1,
                max: 240,
                step: 5,
                onChanged: (v) => setState(
                  () => _pomodoro = _withPomodoro(work: v),
                ),
              ),
              FocusStepper(
                label: l10n.focusShortBreakLength,
                value: _pomodoro.shortBreakMinutes,
                min: 0,
                max: 120,
                onChanged: (v) => setState(
                  () => _pomodoro = _withPomodoro(shortBreak: v),
                ),
              ),
              FocusStepper(
                label: l10n.focusLongBreakLength,
                value: _pomodoro.longBreakMinutes,
                min: 0,
                max: 240,
                step: 5,
                onChanged: (v) => setState(
                  () => _pomodoro = _withPomodoro(longBreak: v),
                ),
              ),
              FocusStepper(
                label: l10n.focusLongBreakEvery,
                value: _pomodoro.roundsBeforeLong,
                min: 1,
                max: 20,
                onChanged: (v) => setState(
                  () => _pomodoro = _withPomodoro(every: v),
                ),
              ),
              FocusStepper(
                label: l10n.focusRounds,
                value: _pomodoro.rounds,
                min: 1,
                max: 20,
                onChanged: (v) => setState(
                  () => _pomodoro = _withPomodoro(rounds: v),
                ),
              ),
            ],
            if (mode == FocusMode.block && runningBlock != null) ...[
              const SizedBox(height: AppSpacing.md),
              PremiumInfoStrip(
                icon: Icons.schedule_rounded,
                child: Text(
                  [
                    if (runningBlock.name.isNotEmpty) runningBlock.name,
                    l10n.focusBlockUntil(
                      AppTimeFormatter.formatTimeOfDay(
                        TimeOfDay.fromDateTime(runningBlock.end.toLocal()),
                        l10n.localeName,
                      ),
                    ),
                  ].join(' · '),
                ),
              ),
            ],
            if (mode == FocusMode.stopwatch) ...[
              const SizedBox(height: AppSpacing.md),
              PremiumInfoStrip(
                icon: Icons.timer_outlined,
                child: Text(l10n.focusStopwatchHint),
              ),
            ],
            if (!linked) ...[
              label(l10n.focusCategory),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  PremiumSelectablePill(
                    label: l10n.focusNoLink,
                    selected: _category == null,
                    dense: true,
                    onTap: () => setState(() => _category = null),
                  ),
                  for (final look in looks)
                    PremiumSelectablePill(
                      label: look.name,
                      icon: look.icon,
                      selected: look.key == _category,
                      dense: true,
                      filledWhenSelected: true,
                      onTap: () => setState(() => _category = look.key),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            PremiumPillButton(
              label: l10n.focusStart,
              leadingIcon: Icons.play_arrow_rounded,
              accentColor: tokens.primaryAccent,
              onPressed: () {
                _mode = mode;
                _start(
                  runningBlock,
                  timeKey: nowBlock?.timeKey,
                  timeCategory: nowBlock?.category,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  PomodoroConfig _withPomodoro({
    int? work,
    int? shortBreak,
    int? longBreak,
    int? every,
    int? rounds,
  }) => PomodoroConfig(
    workMinutes: work ?? _pomodoro.workMinutes,
    shortBreakMinutes: shortBreak ?? _pomodoro.shortBreakMinutes,
    longBreakMinutes: longBreak ?? _pomodoro.longBreakMinutes,
    roundsBeforeLong: every ?? _pomodoro.roundsBeforeLong,
    rounds: rounds ?? _pomodoro.rounds,
  ).normalized;
}

/// "Label   −  25  +" for small whole numbers.
class FocusStepper extends StatelessWidget {
  const FocusStepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1,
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
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: textTheme.bodyMedium)),
          IconButton(
            onPressed: value <= min
                ? null
                : () => onChanged((value - step).clamp(min, max)),
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
          SizedBox(
            width: 44,
            child: Text(
              focusDigits(l10n, value),
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                color: tokens.primaryAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            onPressed: value >= max
                ? null
                : () => onChanged((value + step).clamp(min, max)),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
    );
  }
}
