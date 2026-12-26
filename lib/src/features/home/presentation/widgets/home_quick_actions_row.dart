import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/theme/app_tones.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../quick_actions/app_shortcuts.dart';
import '../quick_actions/dhikr_reminder_home_card.dart';
import '../quick_actions/shortcut_tiles.dart';

/// Home's "দ্রুত প্রবেশ": a title with "সাজান", the Durood & Istighfar card,
/// then the user's shortcuts on one raised card, four to a row (the owner,
/// 2026-12-15; restyled 2026-12-19 with colours from the theme's tones).
class HomeQuickActionsRow extends ConsumerWidget {
  const HomeQuickActionsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final tone = tokens.tones.worship;
    final shortcuts = ref.watch(homeQuickLayoutProvider).visible;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.xs),
                child: Text(
                  l10n.homeQuickActionsTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: () => showHomeQuickArrangeSheet(context),
              icon: const Icon(Icons.edit_rounded, size: 16),
              label: Text(l10n.quickActionsArrange),
              style: FilledButton.styleFrom(
                backgroundColor: tone.tint,
                foregroundColor: tone.ink,
                side: BorderSide(color: tone.border),
                elevation: 0,
                minimumSize: const Size(48, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (AppShortcut.durood.availableHere) const DhikrReminderHomeCard(),
        if (shortcuts.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ToneSurfaceCard(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            child: ShortcutCircleGrid(shortcuts: shortcuts, columns: 4),
          ),
        ],
      ],
    );
  }
}

/// [shortcuts] as badges, [columns] to a row (one fewer on a narrow screen
/// or with large text).
class ShortcutCircleGrid extends StatelessWidget {
  const ShortcutCircleGrid({
    required this.shortcuts,
    required this.columns,
    super.key,
  });

  final List<AppShortcut> shortcuts;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        var perRow = columns;
        if (constraints.maxWidth / perRow < 76 || scale > 1.2) {
          perRow = (perRow - 1).clamp(2, columns);
        }
        final width = constraints.maxWidth / perRow;
        return Wrap(
          runSpacing: AppSpacing.sm,
          children: [
            for (final shortcut in shortcuts)
              SizedBox(
                width: width,
                child: ShortcutGridCell(shortcut: shortcut),
              ),
          ],
        );
      },
    );
  }
}

Future<void> showHomeQuickArrangeSheet(BuildContext context) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _ArrangeSheet(),
  );
}

class _ArrangeSheet extends ConsumerWidget {
  const _ArrangeSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final layout = ref.watch(homeQuickLayoutProvider);
    final notifier = ref.read(homeQuickLayoutProvider.notifier);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.quickActionsArrangeTitle,
                  style: textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.quickActionsArrangeHint,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Flexible(
            child: ReorderableListView(
              shrinkWrap: true,
              buildDefaultDragHandles: false,
              onReorder: (oldIndex, newIndex) {
                final order = [...layout.order];
                if (newIndex > oldIndex) newIndex -= 1;
                order.insert(newIndex, order.removeAt(oldIndex));
                notifier.save(
                  HomeQuickLayout(order: order, hidden: layout.hidden),
                );
              },
              children: [
                for (final (index, shortcut) in layout.order.indexed)
                  ListTile(
                    key: ValueKey(shortcut),
                    leading: ReorderableDragStartListener(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Icon(
                          Icons.drag_indicator_rounded,
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Icon(
                          shortcut.icon,
                          color: shortcut.color(tokens),
                          size: 22,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            shortcut.label(l10n),
                            style: textTheme.titleSmall?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    trailing: Switch(
                      value: !layout.hidden.contains(shortcut),
                      onChanged: (on) => notifier.save(
                        HomeQuickLayout(
                          order: layout.order,
                          hidden: {
                            ...layout.hidden.where((s) => s != shortcut),
                            if (!on) shortcut,
                          },
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Row(
              children: [
                TextButton(
                  onPressed: notifier.reset,
                  child: Text(l10n.quickActionsArrangeReset),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.quickActionsArrangeDone),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
