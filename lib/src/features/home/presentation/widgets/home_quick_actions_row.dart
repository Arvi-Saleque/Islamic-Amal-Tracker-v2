import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../quick_actions/app_shortcuts.dart';
import '../quick_actions/dhikr_reminder_home_card.dart';
import '../quick_actions/ring_circle.dart';

/// Home's "দ্রুত প্রবেশ": the Durood & Istighfar card, then the user's
/// shortcuts as coloured circles with a progress ring (the owner,
/// 2026-12-15). "সাজান" picks which circles show and their order.
class HomeQuickActionsRow extends ConsumerWidget {
  const HomeQuickActionsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final shortcuts = ref.watch(homeQuickLayoutProvider).visible;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.homeQuickActionsTitle.toUpperCase(),
                style: TextStyle(
                  color: tokens.textMuted,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => showHomeQuickArrangeSheet(context),
              icon: const Icon(Icons.edit_rounded, size: 16),
              label: Text(l10n.quickActionsArrange),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        const DhikrReminderHomeCard(),
        if (shortcuts.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ShortcutCircleGrid(shortcuts: shortcuts, columns: 4),
        ],
      ],
    );
  }
}

/// [shortcuts] as circles, [columns] to a row (one fewer on a narrow
/// screen or with large text).
class ShortcutCircleGrid extends StatelessWidget {
  const ShortcutCircleGrid({
    required this.shortcuts,
    required this.columns,
    super.key,
    this.colorOf,
  });

  final List<AppShortcut> shortcuts;
  final int columns;

  /// Overrides each circle's colour (the More page colours by group).
  final Color Function(AppShortcut)? colorOf;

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
          children: [
            for (final shortcut in shortcuts)
              SizedBox(
                width: width,
                child: ShortcutCircle(
                  shortcut: shortcut,
                  color: colorOf?.call(shortcut),
                ),
              ),
          ],
        );
      },
    );
  }
}

class ShortcutCircle extends ConsumerWidget {
  const ShortcutCircle({required this.shortcut, super.key, this.color});

  final AppShortcut shortcut;
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = watchShortcutStatus(ref, l10n, shortcut);
    return RingCircle(
      icon: shortcut.icon,
      color: color ?? shortcut.color(context.tokens),
      label: shortcut.label(l10n),
      status: status.text,
      progress: status.progress,
      highlight: status.highlight,
      onTap: () => openShortcut(context, ref, shortcut),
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
