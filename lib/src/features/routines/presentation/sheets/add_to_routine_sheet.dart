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
  return ref.read(trackerRepositoryProvider).watchAllActiveTrackerItems();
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
          title: 'Add to ${routineSlotLabel(l10n, slot)}',
          subtitle: 'Select an item to add to this routine slot',
          children: [
            asyncItems.when(
              data: (items) {
                final unassignedItems = items
                    .where((i) => i.routineSlot != slot.value)
                    .toList();

                if (unassignedItems.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: PremiumEmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'All caught up!',
                      body: 'All your items are already in this slot.',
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
                        await ref
                            .read(trackerRepositoryProvider)
                            .updateTrackerItemRoutineSlot(
                              trackerItemId: item.id,
                              slot: slot,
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
                                  if (item.routineSlot != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Currently in ${routineSlotLabel(l10n, RoutineSlot.fromValue(item.routineSlot!)!)}',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant
                                            .withValues(alpha: 0.7),
                                      ),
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
                child: PremiumErrorCard(message: err.toString()),
              ),
            ),
          ],
        );
      },
    );
  }
}
