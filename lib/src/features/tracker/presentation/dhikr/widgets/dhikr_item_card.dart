import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/platform/app_platform.dart';
import '../utils/dhikr_tap_target.dart';
import '../../../../challenge/data/challenge_cards.dart';
import '../../../../challenge/presentation/challenge_card_badge.dart';
import '../../../data/tracker_repository.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../../routines/presentation/widgets/routine_helpers.dart';
import '../../../../routines/presentation/widgets/routine_slot_chip.dart';
import '../utils/dhikr_l10n_helper.dart';
import 'dhikr_helpers.dart';
import 'dhikr_item_menu.dart';
import '../../../../../core/database/routine_time_key.dart';
import '../../widgets/arabic_name.dart';
import '../../../../reminders/data/dhikr_interval_service.dart';
import '../../../../reminders/data/reminder_message_text.dart';
import '../../../../reminders/presentation/providers/dhikr_interval_providers.dart';

class DhikrItemCard extends StatefulWidget {
  const DhikrItemCard({
    required this.date,
    required this.item,
    required this.log,
    required this.category,
    required this.reminder,
    required this.selected,
    required this.onSelected,
    required this.onIncrement,
    this.timeNote,
    this.count,
    this.target,
    this.lockNote,
    this.onMarkDone,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final DhikrLog? log;
  final TrackerCategory? category;
  final ReminderRule? reminder;
  final bool selected;
  final VoidCallback onSelected;
  final Future<void> Function(int amount) onIncrement;

  /// A line under the progress, e.g. this routine time's own count in the
  /// Dhikr page's by-time view.
  final String? timeNote;

  /// The count and target shown instead of the day's: one routine time's
  /// own (the Dhikr page's by-time view, 2026-12-07).
  final int? count;
  final int? target;

  /// Set when "+" may not count now (its time has not come, or is over):
  /// the button is grey and this says why, e.g. "৫:৪১ PM থেকে গোনা যাবে".
  final String? lockNote;

  /// "✓ করেছিলাম": marks a time that is over done at once.
  final Future<void> Function()? onMarkDone;

  @override
  State<DhikrItemCard> createState() => _DhikrItemCardState();
}

class _DhikrItemCardState extends State<DhikrItemCard> {
  int? _localCompleted;
  bool _isIncrementing = false;

  bool _marking = false;
  Timer? _settle;

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  static int _savedOf(DhikrItemCard card) =>
      card.count ?? card.log?.completedCount ?? 0;

  int get _saved => _savedOf(widget);

  int get _completed => _localCompleted ?? _saved;

  @override
  void initState() {
    super.initState();
    _localCompleted = _saved;
  }

  @override
  void didUpdateWidget(DhikrItemCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.date != widget.date ||
        _savedOf(oldWidget) != _saved) {
      _localCompleted = _saved;
    }
  }

  Future<void> _markDone() async {
    final onMarkDone = widget.onMarkDone;
    if (onMarkDone == null || _marking) return;
    setState(() => _marking = true);
    try {
      await onMarkDone();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).commonSomethingWentWrong,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  /// The shown count becomes the saved one once the save has had time to
  /// arrive: a save that added less than shown (or nothing, e.g. the
  /// day's limit) left the higher number on screen until the page was
  /// opened again (Play review, 2026-12-07: "came back and the count was
  /// not done").
  void _settleLater(String itemId, DateTime date) {
    if (!mounted) return;
    _settle?.cancel();
    _settle = Timer(dhikrCountSettleDelay, () {
      if (!mounted || _isIncrementing) return;
      if (widget.item.id != itemId || widget.date != date) return;
      if (_localCompleted != _saved) {
        setState(() => _localCompleted = _saved);
      }
    });
  }

  Future<void> _increment(int target) async {
    if (_isIncrementing) {
      return;
    }

    final current = _completed;
    // The amal challenge's Istighfar and Durood count past the target.
    if (dhikrHasNoCap(widget.item)) target = 0;
    if (target > 0 && current >= target) {
      return;
    }

    final next = target > 0
        ? (current + 1).clamp(0, target).toInt()
        : current + 1;
    final delta = next - current;
    if (delta <= 0) {
      return;
    }

    final itemId = widget.item.id;
    final date = widget.date;

    setState(() {
      _isIncrementing = true;
      _localCompleted = next;
    });

    try {
      await widget.onIncrement(delta);
      _settleLater(itemId, date);
    } on DhikrCountNotAdded catch (reason) {
      // Nothing added on purpose (the time is full, or has not started).
      if (!mounted || widget.item.id != itemId || widget.date != date) {
        return;
      }
      setState(() {
        _localCompleted = _saved;
      });
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(reason.message)));
    } catch (_) {
      if (!mounted || widget.item.id != itemId || widget.date != date) {
        return;
      }

      setState(() {
        _localCompleted = _saved;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).commonSomethingWentWrong),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isIncrementing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final completed = _completed;
    final target = widget.target ?? dhikrTargetFor(widget.item, widget.log);
    final progress = target == 0 ? 0.0 : (completed / target).clamp(0.0, 1.0);
    final isTargetReached = target > 0 && completed >= target;
    final locked = widget.lockNote != null;
    final isIncrementDisabled =
        (isTargetReached && !dhikrHasNoCap(widget.item)) ||
        _isIncrementing ||
        locked;

    final localizedTitle = DhikrL10nHelper.localizeItemTitle(
      context,
      widget.item.title,
    );
    final localizedCategory = widget.category != null
        ? DhikrL10nHelper.localizeCategoryName(context, widget.category!.name)
        : l10n.dhikr;

    return PremiumCard(
      selected: widget.selected,
      accent: tokens.dhikrAccent,
      onTap: widget.onSelected,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PremiumRoundBadge(
                icon: dhikrIconForKey(widget.item.iconKey),
                color: widget.selected
                    ? tokens.dhikrAccent
                    : tokens.textSecondary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ArabicAwareName(
                      localizedTitle,
                      maxLines: hasArabicText(localizedTitle) ? 3 : null,
                      overflow: hasArabicText(localizedTitle)
                          ? TextOverflow.ellipsis
                          : null,
                      note: widget.item.description,
                      accent: tokens.dhikrAccent,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: widget.selected
                            ? FontWeight.w700
                            : FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          localizedCategory,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                        if (isCurrentChallengeCard(widget.item, DateTime.now()))
                          const ChallengeCardBadge(),
                        if (widget.item.reminderEnabled)
                          Icon(
                            Icons.notifications_active_rounded,
                            size: AppIconSizes.sm,
                            color: widget.selected
                                ? tokens.dhikrAccent
                                : tokens.textSecondary,
                          ),
                        ..._dhikrRoutineSlotsForItem(widget.item).map((slot) {
                          return RoutineSlotChip(
                            time: slot,
                            accentColor: widget.selected
                                ? tokens.dhikrAccent
                                : tokens.textSecondary,
                          );
                        }),
                      ],
                    ),
                  ],
                ),
              ),
              DhikrItemMenu(item: widget.item, reminder: widget.reminder),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.progress,
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textMuted,
                          ),
                        ),
                        Text(
                          AppTimeFormatter.localizeDigits(
                            '$completed${target > 0 ? '/$target' : ''}',
                            l10n.localeName,
                          ),
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    if (target > 0) ...[
                      const SizedBox(height: AppSpacing.xs),
                      PremiumProgressBar(
                        progress: progress,
                        color: widget.selected
                            ? tokens.dhikrAccent
                            : tokens.textSecondary,
                        height: 6,
                      ),
                    ],
                    if (widget.lockNote != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 12,
                            color: tokens.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              widget.lockNote!,
                              style: textTheme.labelSmall?.copyWith(
                                color: tokens.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (widget.onMarkDone != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: OutlinedButton.icon(
                          onPressed: _marking ? null : _markDone,
                          icon: Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: tokens.dhikrAccent,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: tokens.dhikrAccent,
                            side: BorderSide(
                              color: tokens.dhikrAccent.withValues(alpha: 0.5),
                            ),
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                          ),
                          label: Text(
                            l10n.dhikrMarkDone,
                            style: textTheme.labelMedium?.copyWith(
                              color: tokens.dhikrAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (widget.timeNote != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        widget.timeNote!,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    // The Durood/Istighfar reminder this card counts for:
                    // how often and how many, which is where its target
                    // comes from (2026-12-07).
                    if (dhikrReminderTargetOf(widget.item) > 0)
                      _ReminderScheduleLine(item: widget.item),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
              Material(
                color: isTargetReached
                    ? tokens.success.withValues(alpha: 0.12)
                    : isIncrementDisabled
                    ? tokens.textMuted.withValues(alpha: 0.1)
                    : tokens.dhikrAccent.withValues(alpha: 0.1),
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: isIncrementDisabled ? null : () => _increment(target),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Icon(
                      // Full: a tick, so a done time reads as done (7/7 ✓).
                      isTargetReached ? Icons.check_rounded : Icons.add_rounded,
                      color: isTargetReached
                          ? tokens.success
                          : isIncrementDisabled
                          ? tokens.textMuted
                          : tokens.dhikrAccent,
                      size: AppIconSizes.lg,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The times a dhikr has a target in, then its other times (no repeats).
List<RoutineTimeKey> _dhikrRoutineSlotsForItem(TrackerItem item) {
  final keys = <RoutineTimeKey>[
    for (final value in item.slotTargets.keys) ?RoutineTimeKey.tryParse(value),
    ...RoutineTimeKey.listFromValue(item.routineSlot),
  ];
  final seen = <RoutineTimeKey>{};
  return [
    for (final key in keys)
      if (seen.add(key)) key,
  ];
}

/// "🔔 ৩০ মিনিট পর পর ১১ বার" under a Durood/Istighfar card whose
/// reminder is on.
class _ReminderScheduleLine extends ConsumerWidget {
  const _ReminderScheduleLine({required this.item});

  final TrackerItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = dhikrIntervalKindOf(item);
    // The reminder rings on the phone, never in the browser build.
    if (kind == null || !hasDeviceReminders) return const SizedBox.shrink();
    final settings = ref.watch(dhikrIntervalSettingsProvider(kind)).value;
    if (settings == null || !settings.enabled) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = AppTimeFormatter.localizeDigits(
      l10n.dhikrReminderScheduleNote(
        formatReminderRemaining(
          l10n,
          Duration(minutes: settings.intervalMinutes),
        ),
        '${settings.countPerTap}',
      ),
      l10n.localeName,
    );
    return Padding(
      key: const ValueKey('dhikr-reminder-schedule'),
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          Icon(
            Icons.notifications_active_rounded,
            size: 12,
            color: tokens.textSecondary,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
