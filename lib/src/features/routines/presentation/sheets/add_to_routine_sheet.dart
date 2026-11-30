import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../../../dua/utils/dua_item_title.dart';
import '../../../tracker/data/tracker_repository.dart';
import 'routine_habit_name_dialog.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

final allActiveItemsProvider = StreamProvider.autoDispose<List<TrackerItem>>((
  ref,
) {
  return ref.watch(trackerRepositoryProvider).watchAllActiveTrackerItems();
});

/// Picks an item to put into routine time [slot] (built-in or own).
void showAddToRoutineSheet(BuildContext context, RoutineTimeKey slot) {
  showAppBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddToRoutineSheet(slot: slot),
  );
}

class _AddToRoutineSheet extends ConsumerWidget {
  const _AddToRoutineSheet({required this.slot});

  final RoutineTimeKey slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final asyncItems = ref.watch(allActiveItemsProvider);
    final times = ref.watch(routineTimesProvider).value ?? const [];
    String nameOf(RoutineTimeKey key) =>
        routineTimeKeyName(l10n, key, times) ?? '';

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.3,
      expand: false,
      builder: (context, scrollController) {
        return PremiumBottomSheet(
          controller: scrollController,
          title: l10n.routineAddToSlot(nameOf(slot)),
          subtitle: l10n.routineSelectItemToAdd,
          children: [
            // A habit (walk, exercise, meals) lives only in the routine.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                0,
              ),
              child: OutlinedButton.icon(
                onPressed: () async {
                  final name = await showRoutineHabitNameDialog(
                    context,
                    title: l10n.routineNewHabit,
                  );
                  if (name == null) return;
                  await ref
                      .read(trackerRepositoryProvider)
                      .createRoutineHabit(title: name, keys: [slot]);
                  if (context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.routineNewHabit),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.primaryAccent,
                  minimumSize: const Size.fromHeight(44),
                ),
              ),
            ),
            asyncItems.when(
              data: (items) {
                final unassignedItems = items.where((i) {
                  if (i.routineSlot == null || i.routineSlot!.isEmpty) {
                    return true;
                  }
                  return !RoutineTimeKey.listFromValue(
                    i.routineSlot,
                  ).contains(slot);
                }).toList();

                if (unassignedItems.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: PremiumEmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: l10n.routineAllCaughtUp,
                      body: l10n.routineAllItemsAlreadyInSlot,
                      accentColor: tokens.primaryAccent,
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: unassignedItems.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final item = unassignedItems[index];
                    final sectionColor = tokens.primaryAccent;

                    return InkWell(
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      onTap: () async {
                        await ref
                            .read(trackerRepositoryProvider)
                            .addItemToTime(trackerItemId: item.id, key: slot);
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: tokens.cardBackground,
                          borderRadius: BorderRadius.circular(
                            tokens.cardRadius,
                          ),
                          border: Border.all(color: tokens.borderColor),
                        ),
                        child: Row(
                          children: [
                            PremiumRoundIconBadge(
                              icon: Icons.list_rounded, // fallback icon
                              accent: sectionColor,
                              size: 40,
                              iconSize: 20,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    duaAwareItemTitle(context, ref, item),
                                    style: textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  if (item.routineSlot != null &&
                                      item.routineSlot!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Builder(
                                      builder: (context) {
                                        final slotLabels =
                                            RoutineTimeKey.listFromValue(
                                                  item.routineSlot,
                                                )
                                                .map(nameOf)
                                                .where((n) => n.isNotEmpty)
                                                .join(', ');
                                        if (slotLabels.isEmpty) {
                                          return const SizedBox.shrink();
                                        }
                                        return Text(
                                          l10n.routineCurrentlyIn(slotLabels),
                                          style: textTheme.bodySmall?.copyWith(
                                            color: colorScheme.onSurfaceVariant
                                                .withValues(alpha: 0.7),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Icon(
                              Icons.add_circle_outline_rounded,
                              color: tokens.primaryAccent,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: PremiumErrorCard(message: l10n.commonSomethingWentWrong),
              ),
            ),
          ],
        );
      },
    );
  }
}
