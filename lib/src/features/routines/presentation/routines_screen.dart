import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../tracker/data/tracker_repository.dart';

// ─── Provider ────────────────────────────────────────────────────────────────

final routineItemsProvider =
    StreamProvider<Map<RoutineSlot, List<TrackerItem>>>((ref) {
      return ref.watch(trackerRepositoryProvider).watchItemsByRoutineSlot();
    });

// ─── Screen ──────────────────────────────────────────────────────────────────

class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routineItems = ref.watch(routineItemsProvider);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      children: [
        PremiumScreenHeader(
          title: l10n.routines,
          subtitle: l10n.routinesSubtitle,
          icon: Icons.view_timeline_outlined,
          accent: tokens.amal,
        ),
        const SizedBox(height: AppSpacing.lg),
        routineItems.when(
          data: (grouped) {
            if (grouped.isEmpty) {
              return PremiumEmptyState(
                icon: Icons.view_timeline_outlined,
                title: l10n.noRoutinesYet,
                body: l10n.noRoutinesDescription,
                accentColor: tokens.amal,
              );
            }
            return _RoutineBody(grouped: grouped);
          },
          loading: () => PremiumLoadingCard(accentColor: tokens.amal),
          error: (e, _) => PremiumErrorCard(message: e.toString()),
        ),
      ],
    );
  }
}

// ─── Body ─────────────────────────────────────────────────────────────────────

class _RoutineBody extends StatelessWidget {
  const _RoutineBody({required this.grouped});

  final Map<RoutineSlot, List<TrackerItem>> grouped;

  @override
  Widget build(BuildContext context) {
    final slots = RoutineSlot.values.where((s) => grouped.containsKey(s));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final slot in slots) ...[
          _RoutineSlotSection(slot: slot, items: grouped[slot]!),
          const SizedBox(height: AppSpacing.xl),
        ],
      ],
    );
  }
}

// ─── Slot section ─────────────────────────────────────────────────────────────

class _RoutineSlotSection extends ConsumerWidget {
  const _RoutineSlotSection({required this.slot, required this.items});

  final RoutineSlot slot;
  final List<TrackerItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            PremiumRoundIconBadge(
              icon: _slotIcon(slot),
              accent: tokens.amal,
              size: AppIconSizes.badge,
              iconSize: AppIconSizes.md,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                routineSlotLabel(l10n, slot),
                style: textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Text(
              '${items.length}',
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                _RoutineItemTile(
                  item: items[i],
                  onRemove: () => ref
                      .read(trackerRepositoryProvider)
                      .updateTrackerItemRoutineSlot(
                        trackerItemId: items[i].id,
                        slot: null,
                      ),
                ),
                if (i < items.length - 1)
                  Divider(
                    height: 1,
                    indent: AppSpacing.lg + AppIconSizes.badge + AppSpacing.md,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Item tile ────────────────────────────────────────────────────────────────

class _RoutineItemTile extends StatelessWidget {
  const _RoutineItemTile({required this.item, required this.onRemove});

  final TrackerItem item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final sectionColor = _sectionColor(tokens, item.section);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          PremiumRoundIconBadge(
            icon: _iconForKey(item.iconKey),
            accent: sectionColor,
            size: AppIconSizes.badge,
            iconSize: AppIconSizes.md,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _sectionLabel(l10n, item.section),
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.remove_circle_outline_rounded,
              color: colorScheme.onSurfaceVariant,
              size: AppIconSizes.md,
            ),
            tooltip: l10n.routineSlotRemoved,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }

  Color _sectionColor(AppThemeTokens tokens, String section) {
    return switch (section) {
      'daily_amal' => tokens.amal,
      'dhikr' => tokens.dhikr,
      'reading' => tokens.dua,
      'gunah' => tokens.warning,
      _ => tokens.amal,
    };
  }

  String _sectionLabel(AppLocalizations l10n, String section) {
    return switch (section) {
      'daily_amal' => l10n.amal,
      'dhikr' => l10n.dhikr,
      'reading' => l10n.reading,
      'gunah' => l10n.reflection,
      _ => section,
    };
  }

  IconData _iconForKey(String key) {
    return switch (key) {
      'checklist' => Icons.check_circle_outline_rounded,
      'repeat' => Icons.repeat_rounded,
      'menu_book' => Icons.menu_book_rounded,
      'lock' => Icons.lock_outline_rounded,
      _ => Icons.task_alt_rounded,
    };
  }
}

// ─── Shared helpers ────────────────────────────────────────────────────────────

IconData _slotIcon(RoutineSlot slot) {
  return switch (slot) {
    RoutineSlot.afterFajr => Icons.wb_twilight_rounded,
    RoutineSlot.morning => Icons.wb_sunny_rounded,
    RoutineSlot.afterAsr => Icons.cloud_rounded,
    RoutineSlot.afterMaghrib => Icons.nights_stay_outlined,
    RoutineSlot.beforeSleep => Icons.bedtime_rounded,
    RoutineSlot.friday => Icons.mosque_outlined,
  };
}

/// Returns the localized label for a [RoutineSlot].
/// Used by both this screen and tracker screens.
String routineSlotLabel(AppLocalizations l10n, RoutineSlot slot) {
  return switch (slot) {
    RoutineSlot.afterFajr => l10n.routineSlotAfterFajr,
    RoutineSlot.morning => l10n.routineSlotMorning,
    RoutineSlot.afterAsr => l10n.routineSlotAfterAsr,
    RoutineSlot.afterMaghrib => l10n.routineSlotAfterMaghrib,
    RoutineSlot.beforeSleep => l10n.routineSlotBeforeSleep,
    RoutineSlot.friday => l10n.routineSlotFriday,
  };
}

// ─── Slot picker dialog ────────────────────────────────────────────────────────

/// Result returned when the user clicks Save in [showRoutineSlotPickerDialog].
/// [slot] is the chosen slot, or null to clear the assignment.
/// A null return from the future means the user cancelled.
class RoutineSlotPickResult {
  const RoutineSlotPickResult(this.slot);
  final RoutineSlot? slot;
}

/// A dialog that lets the user pick a [RoutineSlot] or clear the assignment.
/// Returns a [RoutineSlotPickResult] if the user saves, or null if cancelled.
Future<RoutineSlotPickResult?> showRoutineSlotPickerDialog({
  required BuildContext context,
  RoutineSlot? currentSlot,
}) {
  return showDialog<RoutineSlotPickResult>(
    context: context,
    builder: (ctx) => _RoutineSlotPickerDialog(currentSlot: currentSlot),
  );
}

class _RoutineSlotPickerDialog extends StatefulWidget {
  const _RoutineSlotPickerDialog({this.currentSlot});

  final RoutineSlot? currentSlot;

  @override
  State<_RoutineSlotPickerDialog> createState() =>
      _RoutineSlotPickerDialogState();
}

class _RoutineSlotPickerDialogState extends State<_RoutineSlotPickerDialog> {
  RoutineSlot? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentSlot;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
      ),
      backgroundColor: tokens.bottomSheetBackground,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.assignToRoutine,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                // "None" chip to clear the slot
                PremiumCategoryChip(
                  label: l10n.routineSlotNone,
                  icon: Icons.block_rounded,
                  selected: _selected == null,
                  accent: colorScheme.onSurfaceVariant,
                  onSelected: (_) => setState(() => _selected = null),
                ),
                for (final slot in RoutineSlot.values)
                  PremiumCategoryChip(
                    label: routineSlotLabel(l10n, slot),
                    icon: _slotIcon(slot),
                    selected: _selected == slot,
                    accent: tokens.amal,
                    onSelected: (_) => setState(() => _selected = slot),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(
                        context,
                      ).pop(RoutineSlotPickResult(_selected));
                    },
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
