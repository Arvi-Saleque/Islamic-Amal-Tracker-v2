import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../tracker/data/tracker_repository.dart';
import 'routine_helpers.dart';

class RoutineBody extends StatelessWidget {
  const RoutineBody({required this.grouped, super.key});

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
              icon: routineSlotIcon(slot),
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
                  onRemove: () async {
                    final itemId = items[i].id;
                    final oldSlot = slot;

                    await ref
                        .read(trackerRepositoryProvider)
                        .updateTrackerItemRoutineSlot(
                          trackerItemId: itemId,
                          slot: null,
                        );

                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).clearSnackBars();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.routineSlotRemoved),
                        behavior: SnackBarBehavior.floating,
                        action: SnackBarAction(
                          label: l10n.cancel,
                          textColor: tokens.primaryAccent,
                          onPressed: () {
                            ref
                                .read(trackerRepositoryProvider)
                                .updateTrackerItemRoutineSlot(
                                  trackerItemId: itemId,
                                  slot: oldSlot,
                                );
                          },
                        ),
                      ),
                    );
                  },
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
            tooltip: l10n.removeFromRoutine,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }

  Color _sectionColor(AppThemeTokens tokens, String section) {
    switch (section.toLowerCase().trim()) {
      case 'daily_amal':
      case 'dailyamal':
      case 'amal':
        return tokens.amal;
      case 'dhikr':
        return tokens.dhikr;
      case 'reading':
        return tokens.readingAccent;
      case 'gunah':
      case 'reflection':
        return tokens.reflectionAccent;
      case 'dua':
        return tokens.dua;
      default:
        return tokens.primaryAccent;
    }
  }

  String _sectionLabel(AppLocalizations l10n, String section) {
    switch (section.toLowerCase().trim()) {
      case 'daily_amal':
      case 'dailyamal':
      case 'amal':
        return l10n.amal;
      case 'dhikr':
        return l10n.dhikr;
      case 'reading':
        return l10n.reading;
      case 'gunah':
      case 'reflection':
        return l10n.reflection;
      default:
        return section;
    }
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
