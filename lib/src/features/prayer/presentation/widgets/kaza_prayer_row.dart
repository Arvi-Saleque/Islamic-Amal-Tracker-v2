import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/kaza_repository.dart';
import '../sheets/kaza_edit_dialog.dart';
import 'kaza_helpers.dart';

class KazaPrayerRow extends ConsumerWidget {
  const KazaPrayerRow({
    required this.tracker,
    required this.todayCount,
    required this.selectedDate,
    super.key,
  });

  final KazaTracker tracker;
  final int todayCount;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final repo = ref.read(kazaRepositoryProvider);

    final prayerLabel = kazaPrayerLabel(l10n, tracker.prayerName);
    final hasPending = tracker.pendingCount > 0;

    return kazaPanelCard(
      context,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PremiumRoundIconBadge(
                  icon: Icons.mosque_outlined,
                  accent: tokens.prayer,
                  size: 36,
                  iconSize: 18,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    prayerLabel,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showEditPendingDialog(context, ref),
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 14,
                    color: tokens.prayer,
                  ),
                  label: Text(
                    l10n.kazaEditPending,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.prayer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                PremiumMetricChip(
                  label: l10n.kazaPendingLabel,
                  value: '${tracker.pendingCount}',
                  accent: hasPending ? tokens.warning : tokens.success,
                  orientation: Axis.vertical,
                ),
                const SizedBox(width: AppSpacing.sm),
                PremiumMetricChip(
                  label: l10n.kazaCompletedLabel,
                  value: '${tracker.completedCount}',
                  accent: tokens.success,
                  orientation: Axis.vertical,
                ),
                const SizedBox(width: AppSpacing.sm),
                PremiumMetricChip(
                  label: l10n.kazaDailyTarget,
                  value: tracker.dailyTarget != null
                      ? '${tracker.dailyTarget}'
                      : 'â€”',
                  accent: tokens.prayer,
                  orientation: Axis.vertical,
                  onTap: () => _showEditTargetDialog(context, ref),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.kazaTodayLabel}: $todayCount',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                KazaCounterButton(
                  icon: Icons.remove_rounded,
                  enabled: todayCount > 0,
                  onPressed: () => repo.decrementKaza(
                    prayerName: tracker.prayerName,
                    date: selectedDate,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                KazaCounterButton(
                  icon: Icons.add_rounded,
                  enabled: true,
                  onPressed: () => repo.incrementKaza(
                    prayerName: tracker.prayerName,
                    date: selectedDate,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditPendingDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(
      text: tracker.pendingCount > 0 ? '${tracker.pendingCount}' : '',
    );

    final result = await showDialog<int>(
      context: context,
      builder: (context) => KazaEditDialog(
        title: l10n.kazaEditPending,
        label: l10n.kazaPendingCount,
        hint: '0',
        errorText: l10n.kazaCountInvalid,
        allowEmpty: true,
        controller: controller,
      ),
    );

    if (result != null) {
      await ref
          .read(kazaRepositoryProvider)
          .setPendingCount(prayerName: tracker.prayerName, count: result);
    }
  }

  Future<void> _showEditTargetDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(
      text: tracker.dailyTarget != null ? '${tracker.dailyTarget}' : '',
    );

    final result = await showDialog<int?>(
      context: context,
      builder: (context) => KazaEditDialog(
        title: l10n.kazaEditTarget,
        label: l10n.kazaDailyTarget,
        hint: l10n.kazaDailyTargetHint,
        errorText: l10n.kazaTargetInvalid,
        allowEmpty: true,
        controller: controller,
        nullable: true,
      ),
    );

    if (result != null || controller.text.isEmpty) {
      await ref
          .read(kazaRepositoryProvider)
          .setDailyTarget(prayerName: tracker.prayerName, dailyTarget: result);
    }
  }
}
