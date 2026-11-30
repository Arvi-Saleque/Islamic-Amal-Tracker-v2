import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_enums.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../day_planner/presentation/block_reminders.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../../day_planner/presentation/sheets/block_editor_sheet.dart';
import '../../day_planner/presentation/sheets/template_sheet.dart';
import '../../routines/presentation/widgets/routine_helpers.dart';
import '../data/routine_times_repository.dart';
import '../domain/routine_time.dart';
import '../routine_times_providers.dart';
import 'routine_time_editor.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';

/// "New time": add or remove a built-in routine time, make an own time
/// (the block editor), or start from a full-day template. Changing a
/// built-in time's window comes in flow step 3c.
Future<void> showNewRoutineTimeSheet(
  BuildContext context, {
  required DateTime day,
}) async {
  final next = await showAppBottomSheet<_NextSheet>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => NewRoutineTimeSheet(day: day),
  );
  if (next == null || !context.mounted) return;
  switch (next) {
    case _NextSheet.ownTime:
      await showBlockEditorSheet(context, day: day);
    case _NextSheet.template:
      await showPlanTemplateSheet(context, day: day);
  }
}

/// What the sheet asks its caller to open once it is closed.
enum _NextSheet { ownTime, template }

class NewRoutineTimeSheet extends ConsumerWidget {
  const NewRoutineTimeSheet({required this.day, super.key});

  /// The day the routine page shows (for the editor's preview).
  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final times = ref.watch(routineTimesProvider).value ?? const [];
    final items = ref.watch(routineItemsByTimeProvider).value ?? const {};
    bool hasItems(RoutineSlot slot) =>
        items[RoutineTimeKey.builtin(slot)]?.isNotEmpty ?? false;
    bool pinned(RoutineSlot slot) =>
        times.any((time) => time.builtin == slot && time.pinned);

    Future<void> toggle(RoutineSlot slot) async {
      final repository = ref.read(routineTimesRepositoryProvider);
      final messenger = ScaffoldMessenger.of(context);
      if (hasItems(slot)) {
        messenger
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.routineTimeHasItems),
              behavior: SnackBarBehavior.floating,
            ),
          );
        return;
      }
      if (pinned(slot)) {
        // It has no items, so it leaves the routine, with its reminder.
        await repository.unpinBuiltin(slot);
        await removeBlockReminder(ref, '$routineReminderPrefix${slot.value}');
      } else {
        // Its default now (for "Before sleep" maybe the own sleep time's).
        final base = times
            .where((time) => time.builtin == slot)
            .firstOrNull
            ?.defaults;
        await repository.pinBuiltin(
          slot,
          title: routineSlotLabel(l10n, slot),
          start: base?.start,
          end: base?.end,
          repeat: base?.repeat,
        );
      }
    }

    return PremiumBottomSheet(
      title: l10n.routineNewTimeTitle,
      subtitle: l10n.routineNewTimeBody,
      children: [
        Text(
          l10n.routineBuiltinTimes,
          style: textTheme.titleSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final time in times)
          if (time.builtin case final slot?)
            _BuiltinTimeRow(
              time: time,
              inRoutine: pinned(slot) || hasItems(slot),
              onToggle: () => toggle(slot),
              onEdit: () =>
                  showRoutineTimeEditor(context, day: day, time: time),
            ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.routineBuiltinTimesHint,
          style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        PremiumPillButton(
          label: l10n.routineMakeOwnTime,
          leadingIcon: Icons.edit_calendar_rounded,
          accentColor: tokens.primaryAccent,
          onPressed: () => Navigator.of(context).pop(_NextSheet.ownTime),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: TextButton.icon(
            onPressed: () => Navigator.of(context).pop(_NextSheet.template),
            icon: const Icon(Icons.dashboard_customize_rounded, size: 18),
            label: Text(l10n.routineFromTemplate),
          ),
        ),
      ],
    );
  }
}

/// One built-in time: tap to add it to the routine or take it out; the
/// pencil changes its window and days.
class _BuiltinTimeRow extends StatelessWidget {
  const _BuiltinTimeRow({
    required this.time,
    required this.inRoutine,
    required this.onToggle,
    required this.onEdit,
  });

  final RoutineTime time;
  final bool inRoutine;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final slot = time.builtin!;
    final window =
        '${plannerPointLabel(l10n, time.start)} – '
        '${plannerPointLabel(l10n, time.end)}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onToggle,
      leading: Icon(
        inRoutine
            ? Icons.check_circle_rounded
            : Icons.radio_button_unchecked_rounded,
        color: inRoutine ? tokens.primaryAccent : tokens.textMuted,
      ),
      title: Row(
        children: [
          Icon(routineSlotIcon(slot), size: 18, color: tokens.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(routineSlotLabel(l10n, slot))),
        ],
      ),
      subtitle: Text(
        time.isChanged ? l10n.routineTimeChangedWindow(window) : window,
      ),
      trailing: IconButton(
        tooltip: l10n.routineEditTime,
        icon: const Icon(Icons.edit_outlined),
        onPressed: onEdit,
      ),
    );
  }
}
