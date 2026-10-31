import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_enums.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../../day_planner/presentation/sheets/block_editor_sheet.dart';
import '../../day_planner/presentation/sheets/template_sheet.dart';
import '../../routines/presentation/widgets/routine_helpers.dart';
import '../data/routine_times_repository.dart';
import '../domain/routine_time.dart';
import '../routine_times_providers.dart';

/// "New time": add or remove a built-in routine time, make an own time
/// (the block editor), or start from a full-day template. Changing a
/// built-in time's window comes in flow step 3c.
Future<void> showNewRoutineTimeSheet(
  BuildContext context, {
  required DateTime day,
}) async {
  final next = await showModalBottomSheet<_NextSheet>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => const NewRoutineTimeSheet(),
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
  const NewRoutineTimeSheet({super.key});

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
        await repository.unpinBuiltin(slot);
      } else {
        await repository.pinBuiltin(slot, title: routineSlotLabel(l10n, slot));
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
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final slot in RoutineSlot.values)
              FilterChip(
                avatar: Icon(routineSlotIcon(slot), size: 18),
                label: Text(routineSlotLabel(l10n, slot)),
                tooltip: _defaultWindow(l10n, slot),
                selected: pinned(slot) || hasItems(slot),
                onSelected: (_) => toggle(slot),
                selectedColor: tokens.primaryAccent.withValues(alpha: 0.2),
                checkmarkColor: tokens.primaryAccent,
              ),
          ],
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

  /// A built-in time's default window ("Fajr +20 min – Sunrise").
  static String _defaultWindow(AppLocalizations l10n, RoutineSlot slot) {
    final base = builtinRoutineTimeDefaults[slot]!;
    return '${plannerPointLabel(l10n, base.start)} – '
        '${plannerPointLabel(l10n, base.end)}';
  }
}
