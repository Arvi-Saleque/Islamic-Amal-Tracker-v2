import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../../tracker/presentation/dhikr/utils/dhikr_tap_target.dart';
import '../../../tracker/presentation/dhikr/widgets/dhikr_tasbih_counter.dart';
import '../models/routine_item_progress.dart';
import '../providers/routine_dua_title.dart';
import '../providers/routine_progress_provider.dart';
import '../widgets/routine_helpers.dart';

// The dhikr session of a routine time (routine redesign step 3,
// 2026-11-14): the time's dhikr one after another on the big tasbih
// counter; reaching a dhikr's target buzzes and moves to the next one.

/// The dhikr items among [items], in their routine order.
List<String> routineDhikrIds(List<RoutineItemProgress> items) => [
  for (final entry in items)
    if (routineItemCategory(entry.item) == RoutineItemCategory.dhikr)
      entry.item.id,
];

/// Where the session opens: at [startItemId] when given, else at the first
/// dhikr not finished (the first one when all are finished).
int routineDhikrSessionStart(
  List<String> ids,
  List<RoutineItemProgress> items, {
  String? startItemId,
}) {
  if (startItemId != null) {
    final at = ids.indexOf(startItemId);
    if (at >= 0) return at;
  }
  final done = {
    for (final entry in items)
      if (entry.isComplete) entry.item.id,
  };
  final open = ids.indexWhere((id) => !done.contains(id));
  return open < 0 ? 0 : open;
}

/// Opens the session over the whole screen with the dhikr of routine time
/// [slot], counted on [day] (the day the time belongs to: the day before
/// for a time carried over past midnight, routine review #7).
Future<void> openRoutineDhikrSession(
  BuildContext context, {
  required RoutineTimeKey slot,
  required DateTime day,
  required String timeName,
  required List<RoutineItemProgress> items,
  String? startItemId,
}) async {
  final ids = routineDhikrIds(items);
  if (ids.isEmpty) return;
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => RoutineDhikrSessionPage(
        slot: slot,
        day: day,
        timeName: timeName,
        itemIds: ids,
        initialIndex: routineDhikrSessionStart(
          ids,
          items,
          startItemId: startItemId,
        ),
      ),
    ),
  );
}

class RoutineDhikrSessionPage extends ConsumerStatefulWidget {
  const RoutineDhikrSessionPage({
    required this.slot,
    required this.day,
    required this.timeName,
    required this.itemIds,
    required this.initialIndex,
    super.key,
  });

  final RoutineTimeKey slot;

  /// The day the counts are written to.
  final DateTime day;
  final String timeName;
  final List<String> itemIds;
  final int initialIndex;

  @override
  ConsumerState<RoutineDhikrSessionPage> createState() =>
      _RoutineDhikrSessionPageState();
}

class _RoutineDhikrSessionPageState
    extends ConsumerState<RoutineDhikrSessionPage> {
  late final PageController _pages;
  late int _index;

  /// Dhikr already at their target when their page was opened: they are
  /// not skipped again on their own.
  final _doneOnArrival = <String>{};

  /// Dhikr whose finishing already moved the session on.
  final _advanced = <String>{};

  int get _count => widget.itemIds.length;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, _count - 1);
    _pages = PageController(initialPage: _index);
    _noteArrival(_index);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Map<String, RoutineItemProgress> _progressById() {
    final summary = ref
        .read(routineProgressForDayProvider(widget.day))
        .value?[widget.slot];
    return {
      for (final entry in summary?.items ?? const <RoutineItemProgress>[])
        entry.item.id: entry,
    };
  }

  void _noteArrival(int page) {
    if (page >= _count) return;
    final id = widget.itemIds[page];
    if (_progressById()[id]?.isComplete ?? false) _doneOnArrival.add(id);
  }

  void _goTo(int page) {
    if (page < 0 || page > _count) return;
    _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  /// The time has its own target: the counter shows the time's count, else
  /// the day's.
  bool _ownTarget(RoutineItemProgress progress) =>
      (getSessionTargetForSlot(progress.item, widget.slot) ?? 0) > 0;

  int? _overallTarget(RoutineItemProgress progress) {
    final overall = routineDhikrOverallTarget(progress);
    return overall == 0 ? null : overall;
  }

  /// Whether [progress]'s dhikr counts in this time now (the user's rule,
  /// 2026-12-07: only while the time runs).
  DhikrTimeGate _gateOf(
    RoutineItemProgress progress,
    RoutineDayView? view,
    DateTime now,
  ) => dhikrTimeGate(
    item: progress.item,
    key: widget.slot,
    view: view,
    date: widget.day,
    now: now,
  );

  /// "✓ করেছিলাম": this time of [progress]'s dhikr, over and not full,
  /// marked done at once.
  Future<void> _markDone(RoutineItemProgress progress) {
    return ref
        .read(trackerRepositoryProvider)
        .markDhikrTimesDone(
          trackerItemId: progress.item.id,
          date: widget.day,
          targets: {
            widget.slot: dhikrRoutineSlotTarget(progress.item, widget.slot),
          },
          targetCount: _overallTarget(progress),
        );
  }

  Future<void> _add(RoutineItemProgress progress, int amount) {
    if (amount > 0 &&
        !_gateOf(
          progress,
          ref.read(routineDayViewProvider(widget.day)).value,
          DateTime.now(),
        ).isOpen) {
      return Future.value();
    }
    final current = routineDhikrCount(progress, widget.slot);
    var delta = amount;
    // Never below zero, never past the target. The repository caps the
    // saved counts again inside the write, so fast taps that see an older
    // count never pass the target (routine review #11).
    if (current.current + delta < 0) delta = -current.current;
    if (current.target > 0 && current.current + delta > current.target) {
      delta = current.target - current.current;
    }
    if (delta == 0) return Future.value();
    return ref
        .read(trackerRepositoryProvider)
        .addDhikrCount(
          trackerItemId: progress.item.id,
          date: widget.day,
          amount: delta,
          targetCount: _overallTarget(progress),
          routineSlot: widget.slot,
          // "−" on the day's count takes from the day, not only from what
          // this time counted (routine review #1).
          limitToSlot: _ownTarget(progress),
        );
  }

  /// "রিসেট": the time's count to 0 when the time has its own target (the
  /// day's count goes down by as much), else the day's count to 0, as the
  /// dhikr page does (routine review #1).
  Future<void> _reset(RoutineItemProgress progress) {
    final repository = ref.read(trackerRepositoryProvider);
    if (_ownTarget(progress)) {
      return repository.setDhikrSlotCount(
        trackerItemId: progress.item.id,
        date: widget.day,
        routineSlot: widget.slot,
        count: 0,
        targetCount: _overallTarget(progress),
      );
    }
    return repository.setDhikrCount(
      trackerItemId: progress.item.id,
      date: widget.day,
      completedCount: 0,
      targetCount: _overallTarget(progress),
    );
  }

  /// "ফিরিয়ে নিন" after [_reset]: the log as it is now (the day's count and
  /// every time's). Taken at the reset with the repository in hand, so it
  /// works after another dhikr is shown or the session is closed (routine
  /// review #4).
  Future<void> Function() _captureRestore(RoutineItemProgress progress) {
    final repository = ref.read(trackerRepositoryProvider);
    final counts = DhikrLogCounts(
      completedCount: progress.completedCount?.toInt() ?? 0,
      sessionCounts: {...?progress.sessionCounts},
    );
    final itemId = progress.item.id;
    final day = widget.day;
    final target = _overallTarget(progress);
    return () => repository.restoreDhikrLog(
      trackerItemId: itemId,
      date: day,
      counts: counts,
      targetCount: target,
    );
  }

  /// Moves on once the dhikr on screen reaches its target (once, and not
  /// for a dhikr that was already finished when its page opened).
  void _maybeAdvance(String id, bool reached) {
    if (!reached || _doneOnArrival.contains(id) || _advanced.contains(id)) {
      return;
    }
    _advanced.add(id);
    HapticFeedback.heavyImpact();
    final from = _index;
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted && _index == from) _goTo(from + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    String digits(int value) =>
        AppTimeFormatter.localizeDigits(value.toString(), l10n.localeName);

    final summary = ref
        .watch(routineProgressForDayProvider(widget.day))
        .value?[widget.slot];
    final byId = {
      for (final entry in summary?.items ?? const <RoutineItemProgress>[])
        entry.item.id: entry,
    };
    final doneCount = widget.itemIds
        .where((id) => byId[id]?.isComplete ?? false)
        .length;
    final onFinish = _index >= _count;
    final view = ref.watch(routineDayViewProvider(widget.day)).value;
    final now = ref.watch(minuteTickerProvider);
    // What the top says when this time is not running: when it opens, or
    // that it is over.
    String? banner;
    if (!onFinish) {
      final progress = byId[widget.itemIds[_index]];
      if (progress != null) {
        final gate = _gateOf(progress, view, now);
        banner = switch (gate.state) {
          DhikrTimeGateState.open => null,
          DhikrTimeGateState.notYet => l10n.dhikrSessionNotYet(
            widget.timeName,
            dhikrGateClock(l10n, gate.start!),
          ),
          DhikrTimeGateState.over =>
            gate.canMarkDone
                ? l10n.dhikrSessionOver(widget.timeName)
                : l10n.dhikrSessionClosed(widget.timeName),
        };
      }
    }

    if (!onFinish) {
      final id = widget.itemIds[_index];
      final progress = byId[id];
      if (progress != null) {
        final count = routineDhikrCount(progress, widget.slot);
        final reached = count.target > 0 && count.current >= count.target;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _maybeAdvance(id, reached),
        );
      }
    }

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.md,
                0,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  Expanded(
                    child: Text(
                      l10n.dhikrSessionTitle(widget.timeName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    onFinish
                        ? '${digits(doneCount)}/${digits(_count)}'
                        : '${digits(_index + 1)}/${digits(_count)}',
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.dhikrAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (_count > 1 && _count <= 15)
              _SessionDots(
                count: _count,
                index: _index,
                done: [
                  for (final id in widget.itemIds)
                    byId[id]?.isComplete ?? false,
                ],
              ),
            if (banner != null)
              Container(
                margin: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  0,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: tokens.dhikrAccent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: tokens.dhikrAccent.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 18,
                      color: tokens.dhikrAccent,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        banner,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _count + 1,
                onPageChanged: (page) {
                  _noteArrival(page);
                  setState(() => _index = page);
                },
                itemBuilder: (context, page) {
                  if (page >= _count) {
                    return _SessionFinish(
                      done: doneCount,
                      total: _count,
                      onBack: () => Navigator.of(context).maybePop(),
                      onRest: doneCount < _count
                          ? () => _goTo(
                              widget.itemIds.indexWhere(
                                (id) => !(byId[id]?.isComplete ?? false),
                              ),
                            )
                          : null,
                    );
                  }
                  final progress = byId[widget.itemIds[page]];
                  if (progress == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final count = routineDhikrCount(progress, widget.slot);
                  final gate = _gateOf(progress, view, now);
                  final full =
                      count.target > 0 && count.current >= count.target;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xl,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    child: DhikrTasbihCounter(
                      key: ValueKey('${progress.item.id}-${widget.slot.value}'),
                      title: routineItemTitle(context, ref, progress.item),
                      subtitle: null,
                      completed: count.current,
                      target: count.target,
                      onAdd: () => _add(progress, 1),
                      onMinus: () => _add(progress, -1),
                      onPlusTen: () => _add(progress, 10),
                      onCustomAmount: (amount) => _add(progress, amount),
                      onReset: () => _reset(progress),
                      captureRestore: () => _captureRestore(progress),
                      lockNote: full
                          ? null
                          : dhikrGateNote(
                              l10n,
                              gate,
                              done: count.current,
                              target: count.target,
                            ),
                      onMarkDone:
                          !full && gate.canMarkDone && _ownTarget(progress)
                          ? () => _markDone(progress)
                          : null,
                    ),
                  );
                },
              ),
            ),
            if (!onFinish)
              _SessionBar(
                isFirst: _index == 0,
                isLast: _index == _count - 1,
                nextTitle: _index + 1 < _count
                    ? switch (byId[widget.itemIds[_index + 1]]) {
                        final next? => routineItemTitle(
                          context,
                          ref,
                          next.item,
                        ),
                        null => null,
                      }
                    : null,
                onPrevious: () => _goTo(_index - 1),
                onNext: () => _goTo(_index + 1),
              ),
          ],
        ),
      ),
    );
  }
}

class _SessionDots extends StatelessWidget {
  const _SessionDots({
    required this.count,
    required this.index,
    required this.done,
  });

  final int count;
  final int index;
  final List<bool> done;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == index ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == index
                      ? tokens.dhikrAccent
                      : done[i]
                      ? tokens.successColor
                      : tokens.borderColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// ‹  "Next"  › with the next dhikr's name. Counting is on the counter.
class _SessionBar extends StatelessWidget {
  const _SessionBar({
    required this.isFirst,
    required this.isLast,
    required this.nextTitle,
    required this.onPrevious,
    required this.onNext,
  });

  final bool isFirst;
  final bool isLast;
  final String? nextTitle;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        border: Border(top: BorderSide(color: tokens.borderColor)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              nextTitle == null
                  ? l10n.dhikrSessionAutoNext
                  : l10n.duaReaderUpNext(nextTitle!),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.labelMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: l10n.dhikrSessionPrevious,
                  onPressed: isFirst ? null : onPrevious,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onNext,
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.dhikrAccent,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: Icon(
                      isLast ? Icons.flag_rounded : Icons.arrow_forward_rounded,
                    ),
                    label: Text(
                      isLast ? l10n.duaReaderFinish : l10n.duaReaderNext,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton.outlined(
                  tooltip: l10n.dhikrSessionNext,
                  onPressed: onNext,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionFinish extends StatelessWidget {
  const _SessionFinish({
    required this.done,
    required this.total,
    required this.onBack,
    required this.onRest,
  });

  final int done;
  final int total;
  final VoidCallback onBack;
  final VoidCallback? onRest;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    String digits(int value) =>
        AppTimeFormatter.localizeDigits(value.toString(), l10n.localeName);
    final allDone = done >= total;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              allDone ? Icons.verified_rounded : Icons.repeat_rounded,
              size: 64,
              color: allDone ? tokens.successColor : tokens.dhikrAccent,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              allDone ? l10n.duaReaderAllReadTitle : l10n.dhikrSessionSomeLeft,
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.dhikrSessionDoneCount(digits(done), digits(total)),
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (onRest != null) ...[
              FilledButton(
                onPressed: onRest,
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.dhikrAccent,
                  minimumSize: const Size(220, 48),
                ),
                child: Text(l10n.dhikrSessionRest),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            OutlinedButton(
              onPressed: onBack,
              style: OutlinedButton.styleFrom(minimumSize: const Size(220, 48)),
              child: Text(l10n.duaReaderBack),
            ),
          ],
        ),
      ),
    );
  }
}
