import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/platform/app_platform.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../widgets/models/widget_action_event.dart';
import '../../widgets/services/widget_action_sync_service.dart';
import '../data/routine_sticky.dart';
import 'routine_sticky_sync.dart';

/// A tap on "Re-plan" in the missed notification: the routine page opens
/// the re-plan sheet.
class PendingRoutineReplan extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final pendingRoutineReplanProvider =
    NotifierProvider<PendingRoutineReplan, bool>(PendingRoutineReplan.new);

/// At the top of the routine page: today's missed times, with "Re-plan"
/// (also opens the sheet for the missed notification's "Re-plan").
class RoutineMissedCard extends ConsumerWidget {
  const RoutineMissedCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!hasAndroidNativeFeatures) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final missed = ref.watch(routineMissedProvider);
    if (ref.watch(pendingRoutineReplanProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || !ref.read(pendingRoutineReplanProvider)) return;
        ref.read(pendingRoutineReplanProvider.notifier).set(false);
        showRoutineReplanSheet(context);
      });
    }
    if (missed.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: PremiumCard(
        accent: tokens.warningColor,
        onTap: () => showRoutineReplanSheet(context),
        child: Row(
          children: [
            Icon(Icons.event_repeat_rounded, color: tokens.warningColor),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.routineSupportMissedTitle(
                      _digits('${missed.length}', l10n),
                    ),
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    missed.map((w) => w.name).join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            PremiumPillButton(
              label: l10n.routineSupportReplan,
              accentColor: tokens.warningColor,
              onPressed: () => showRoutineReplanSheet(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Near the reminders switch on the routine page (Android): the routine
/// support switch and the day's summary time.
class RoutineSupportPanel extends ConsumerWidget {
  const RoutineSupportPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!hasAndroidNativeFeatures) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final settings = ref.watch(routineSupportProvider).value;
    if (settings == null) return const SizedBox.shrink();
    final summary = settings.summary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: Icon(
            Icons.task_alt_rounded,
            color: settings.all ? tokens.primaryAccent : tokens.textMuted,
          ),
          title: Text(l10n.routineSupportTitle),
          subtitle: Text(l10n.routineSupportHint),
          value: settings.all,
          onChanged: (on) => setRoutineSupportOn(ref, on),
        ),
        if (settings.all)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(
              Icons.nightlight_round,
              color: summary != null ? tokens.primaryAccent : tokens.textMuted,
            ),
            title: Text(
              l10n.routineSupportSummaryLabel(
                plannerClock(
                  summary ?? RoutineSupportSettings.defaultSummary,
                  l10n.localeName,
                ),
              ),
            ),
            subtitle: Text(l10n.routineSupportSummaryHint),
            value: summary != null,
            onChanged: (on) => setRoutineSupportSummary(
              ref,
              on ? RoutineSupportSettings.defaultSummary : null,
            ),
          ),
        if (settings.all && summary != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              icon: const Icon(Icons.schedule_rounded, size: 18),
              label: Text(l10n.routineSupportSummaryChange),
              onPressed: () async {
                final picked = await AppTimePicker.show(
                  context: context,
                  initialTime: TimeOfDay(
                    hour: summary ~/ 60,
                    minute: summary % 60,
                  ),
                  title: l10n.routineSupportSummaryChange,
                );
                if (picked == null) return;
                await setRoutineSupportSummary(
                  ref,
                  picked.hour * 60 + picked.minute,
                );
              },
            ),
          ),
      ],
    );
  }
}

String _digits(String text, AppLocalizations l10n) =>
    AppTimeFormatter.localizeDigits(text, l10n.localeName);

String _range(AppLocalizations l10n, DateTime from, DateTime to) {
  String clock(DateTime t) =>
      plannerClock(t.hour * 60 + t.minute, l10n.localeName);
  return '${clock(from)}–${clock(to)}';
}

/// The re-plan sheet: today's missed times, each done / now / skip, or all
/// at once (now back to back, later in free time, or tomorrow).
Future<void> showRoutineReplanSheet(BuildContext context) =>
    showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _ReplanSheet(),
    );

class _ReplanSheet extends ConsumerWidget {
  const _ReplanSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final missed = ref.watch(routineMissedProvider);
    final today = ref.watch(todayDateProvider);

    Future<void> moves(Map<String, (DateTime, DateTime)> moves) =>
        moveRoutineTimesToday(ref, today, moves);

    return PremiumBottomSheet(
      title: l10n.routineSupportReplanTitle,
      children: [
        if (missed.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text(
              l10n.routineSupportNothingLeft,
              style: TextStyle(color: tokens.textSecondary),
            ),
          )
        else ...[
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              PremiumPillButton(
                label: l10n.routineSupportAllNow,
                leadingIcon: Icons.play_arrow_rounded,
                accentColor: tokens.primaryAccent,
                onPressed: () => moves(planBackToBack(missed, DateTime.now())),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.view_timeline_outlined, size: 18),
                label: Text(l10n.routineSupportFreeSlots),
                onPressed: () => _freeSlots(context, ref, missed, moves),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.redo_rounded, size: 18),
                label: Text(l10n.routineSupportAllTomorrow),
                onPressed: () async {
                  for (final w in missed) {
                    await _skip(ref, w);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (final w in missed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: PremiumCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      w.name,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _range(l10n, w.start, w.end),
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: [
                        if (w.done != null)
                          TextButton(
                            onPressed: () => _done(ref, w),
                            child: Text(l10n.routineSupportDidIt),
                          ),
                        TextButton(
                          onPressed: () {
                            final now = DateTime.now();
                            moves({w.key: (now, now.add(w.duration))});
                          },
                          child: Text(l10n.routineSupportDoNow),
                        ),
                        TextButton(
                          onPressed: () => _skip(ref, w),
                          child: Text(l10n.routineSupportSkipToday),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

WidgetActionEvent _event(
  RoutineStickyWindow w,
  String type,
  String itemId, {
  int amount = 1,
  String? slot,
}) => WidgetActionEvent(
  id: 'routine_${type}_${itemId}_${DateTime.now().microsecondsSinceEpoch}',
  type: type,
  prayerKey: null,
  partId: null,
  partType: null,
  trackerItemId: itemId,
  dateIso: w.day,
  createdAtIso: DateTime.now().toIso8601String(),
  source: 'routine_support',
  synced: false,
  amount: amount,
  routineSlot: slot ?? w.key,
);

Future<void> _done(WidgetRef ref, RoutineStickyWindow w) async {
  final sync = ref.read(widgetActionSyncServiceProvider);
  for (final e in w.done ?? const <RoutineDoneEvent>[]) {
    await sync.applyRoutineEvent(
      _event(w, e.type, e.id, amount: e.amount, slot: e.slot),
    );
  }
}

Future<void> _skip(WidgetRef ref, RoutineStickyWindow w) async {
  await ref
      .read(widgetActionSyncServiceProvider)
      .applyRoutineEvent(_event(w, routineTimeSkipEventType, w.key));
  // A built-in time's skip is kept on the phone, outside the database.
  ref.invalidate(routineStickyPlanProvider);
}

/// (b) Shows where the missed times would go later today, then saves.
Future<void> _freeSlots(
  BuildContext context,
  WidgetRef ref,
  List<RoutineStickyWindow> missed,
  Future<void> Function(Map<String, (DateTime, DateTime)>) save,
) async {
  final l10n = AppLocalizations.of(context);
  final now = DateTime.now();
  final plan = ref.read(routineStickyPlanProvider).value;
  final today = ref.read(todayDateProvider);
  final busy = [
    for (final w in plan?.windows ?? const <RoutineStickyWindow>[])
      if (w.day == routineDayKey(today) && w.end.isAfter(now)) (w.start, w.end),
  ];
  final moves = planFreeSlots(
    missed,
    busy: busy,
    now: now,
    dayEnd: DateTime(now.year, now.month, now.day, 23, 59),
  );
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.routineSupportFreeSlots),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final w in missed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                '${w.name}: ${switch (moves[w.key]) {
                  (final from, final to) => _range(l10n, from, to),
                  null => l10n.routineSupportNoRoom,
                }}',
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: moves.isEmpty
              ? null
              : () => Navigator.pop(dialogContext, true),
          child: Text(l10n.routineSupportConfirm),
        ),
      ],
    ),
  );
  if (ok == true) await save(moves);
}
