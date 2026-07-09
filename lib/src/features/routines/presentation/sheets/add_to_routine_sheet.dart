import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../widgets/routine_helpers.dart';

final allActiveItemsProvider = StreamProvider.autoDispose<List<TrackerItem>>((
  ref,
) {
  return ref.watch(trackerRepositoryProvider).watchAllActiveTrackerItems();
});

void showAddToRoutineSheet(BuildContext context, RoutineSlot slot) {
  showModalBottomSheet(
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

  final RoutineSlot slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final asyncItems = ref.watch(allActiveItemsProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.3,
      expand: false,
      builder: (context, scrollController) {
        return PremiumBottomSheet(
          controller: scrollController,
          title: l10n.routineAddToSlot(routineSlotLabel(l10n, slot)),
          subtitle: l10n.routineSelectItemToAdd,
          children: [
            asyncItems.when(
              data: (items) {
                final unassignedItems = items.where((i) {
                  if (i.routineSlot == null || i.routineSlot!.isEmpty) {
                    return true;
                  }
                  final slots = i.routineSlot!.split(',').map((s) => s.trim());
                  return !slots.contains(slot.value);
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
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final item = unassignedItems[index];
                    final sectionColor = tokens.primaryAccent;

                    return InkWell(
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      onTap: () async {
                        final currentSlotsString = item.routineSlot;
                        final List<RoutineSlot> nextSlots = [];
                        if (currentSlotsString != null &&
                            currentSlotsString.isNotEmpty) {
                          final currentSlots = currentSlotsString
                              .split(',')
                              .map((s) => s.trim())
                              .map((val) => RoutineSlot.fromValue(val))
                              .whereType<RoutineSlot>();
                          nextSlots.addAll(currentSlots);
                        }
                        if (!nextSlots.contains(slot)) {
                          nextSlots.add(slot);
                        }
                        await ref
                            .read(trackerRepositoryProvider)
                            .updateTrackerItemRoutineSlots(
                              trackerItemId: item.id,
                              slots: nextSlots,
                            );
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
                                    item.title,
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
                                        final slotLabels = item.routineSlot!
                                            .split(',')
                                            .map((s) => s.trim())
                                            .map(
                                              (val) =>
                                                  RoutineSlot.fromValue(val),
                                            )
                                            .whereType<RoutineSlot>()
                                            .map(
                                              (s) => routineSlotLabel(l10n, s),
                                            )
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
