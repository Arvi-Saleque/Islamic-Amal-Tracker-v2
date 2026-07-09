import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../../tracker/presentation/reading/widgets/reading_helpers.dart';
import '../../../tracker/presentation/reading/sheets/log_reading/log_reading_sheet.dart';
import '../../../tracker/presentation/reflection/sheets/log_reflection_sheet.dart';
import '../models/routine_item_progress.dart';
import 'routine_helpers.dart';
import '../sheets/add_to_routine_sheet.dart';
import '../../../dua/presentation/sheets/dua_detail_sheet.dart';
import '../routine_showcase.dart';

class RoutineBody extends StatefulWidget {
  const RoutineBody({required this.summaryMap, super.key});

  final Map<RoutineSlot, RoutineSlotSummary> summaryMap;

  @override
  State<RoutineBody> createState() => _RoutineBodyState();
}

class _RoutineBodyState extends State<RoutineBody> {
  RoutineSlot? _selectedSlot;

  @override
  Widget build(BuildContext context) {
    final isFriday = DateTime.now().weekday == DateTime.friday;
    final allSlots = RoutineSlot.values
        .where((s) => s != RoutineSlot.friday || isFriday)
        .toList();
    final slotsToShow = _selectedSlot == null
        ? allSlots
        : allSlots.where((s) => s == _selectedSlot).toList();
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;

    bool hasAmal = false;
    bool hasDhikr = false;
    bool hasReading = false;
    bool hasDua = false;

    bool isDua(TrackerItem item) {
      final metaRaw = item.metadataJson;
      if (metaRaw == null || metaRaw.isEmpty) return false;
      try {
        final meta = jsonDecode(metaRaw);
        return meta['source'] == 'dua';
      } catch (_) {
        return false;
      }
    }

    if (slotsToShow.isNotEmpty) {
      final firstSlot = slotsToShow.firstWhere(
        (slot) =>
            widget.summaryMap.containsKey(slot) &&
            widget.summaryMap[slot]!.items.isNotEmpty,
        orElse: () => slotsToShow.first,
      );
      final slotSummary = widget.summaryMap[firstSlot];
      if (slotSummary != null) {
        for (final progress in slotSummary.items) {
          final item = progress.item;
          final sec = item.section.toLowerCase().trim();
          final isD = isDua(item);
          if ((sec == 'daily_amal' || sec == 'amal' || sec == 'dailyamal') &&
              !isD) {
            hasAmal = true;
          } else if (sec == 'dhikr') {
            hasDhikr = true;
          } else if (sec == 'reading') {
            hasReading = true;
          } else if (isD) {
            hasDua = true;
          }
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RoutineShowcase.buildTarget(
          context,
          key: RoutineShowcase.slotSelectorKey,
          hasAmal: hasAmal,
          hasDhikr: hasDhikr,
          hasReading: hasReading,
          hasDua: hasDua,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: Text(l10n.all),
                  selected: _selectedSlot == null,
                  onSelected: (_) => setState(() => _selectedSlot = null),
                  selectedColor: tokens.primaryAccent.withValues(alpha: 0.2),
                  checkmarkColor: tokens.primaryAccent,
                  labelStyle: TextStyle(
                    color: _selectedSlot == null
                        ? tokens.primaryAccent
                        : colorScheme.onSurface,
                    fontWeight: _selectedSlot == null
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                for (final s in allSlots) ...[
                  FilterChip(
                    label: Text(routineSlotLabel(l10n, s)),
                    selected: _selectedSlot == s,
                    onSelected: (_) => setState(
                      () => _selectedSlot = _selectedSlot == s ? null : s,
                    ),
                    selectedColor: tokens.primaryAccent.withValues(alpha: 0.2),
                    checkmarkColor: tokens.primaryAccent,
                    labelStyle: TextStyle(
                      color: _selectedSlot == s
                          ? tokens.primaryAccent
                          : colorScheme.onSurface,
                      fontWeight: _selectedSlot == s
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        (() {
          final firstPopulatedIndex = slotsToShow.indexWhere(
            (slot) =>
                widget.summaryMap.containsKey(slot) &&
                widget.summaryMap[slot]!.items.isNotEmpty,
          );
          final targetShowcaseIndex = firstPopulatedIndex != -1
              ? firstPopulatedIndex
              : 0;

          return Column(
            children: [
              for (var i = 0; i < slotsToShow.length; i++) ...[
                if (widget.summaryMap.containsKey(slotsToShow[i]) &&
                    widget.summaryMap[slotsToShow[i]]!.items.isNotEmpty)
                  _RoutineSlotSection(
                    summary: widget.summaryMap[slotsToShow[i]]!,
                    isLast: i == slotsToShow.length - 1,
                    isFirstVisible: i == targetShowcaseIndex,
                  )
                else
                  _EmptyRoutineSlotSection(
                    slot: slotsToShow[i],
                    isLast: i == slotsToShow.length - 1,
                    isFirstVisible: i == targetShowcaseIndex,
                  ),
                if (i < slotsToShow.length - 1)
                  const SizedBox(height: AppSpacing.md),
              ],
            ],
          );
        })(),
      ],
    );
  }
}

class _EmptyRoutineSlotSection extends StatelessWidget {
  const _EmptyRoutineSlotSection({
    required this.slot,
    required this.isLast,
    required this.isFirstVisible,
  });

  final RoutineSlot slot;
  final bool isLast;
  final bool isFirstVisible;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final headerRow = Row(
      children: [
        Expanded(
          child: Text(
            routineSlotLabel(l10n, slot),
            style: textTheme.titleSmall?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.55),
              fontWeight: FontWeight.w700,
              letterSpacing: -0.1,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: colorScheme.onSurface.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            '0',
            style: textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );

    final emptyBox = InkWell(
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      onTap: () => showAddToRoutineSheet(context, slot),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: tokens.cardBackground.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(
            color: tokens.borderColor.withValues(alpha: 0.3),
            width: 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.add_circle_outline_rounded,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              size: 20,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.noItemsInRoutineSlot,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.9,
                      ),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.assignRoutineSlotHint,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.6,
                      ),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final addBtn = TextButton.icon(
      onPressed: () => showAddToRoutineSheet(context, slot),
      icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
      label: Text(l10n.assignRoutineSlotHint),
      style: TextButton.styleFrom(
        foregroundColor: tokens.primaryAccent,
        visualDensity: VisualDensity.compact,
      ),
    );

    return Stack(
      children: [
        if (!isLast)
          Positioned(
            top: 38,
            bottom: -AppSpacing.md,
            left: 19 - 1,
            child: Container(
              width: 2,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tokens.borderColor.withValues(alpha: 0.3),
                    tokens.borderColor.withValues(alpha: 0.05),
                  ],
                ),
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PremiumRoundIconBadge(
              icon: routineSlotIcon(slot),
              accent: tokens.primaryAccent.withValues(alpha: 0.35),
              size: 38,
              iconSize: 18,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  isFirstVisible
                      ? RoutineShowcase.buildTarget(
                          context,
                          key: RoutineShowcase.slotHeaderKey,
                          hasAmal: false,
                          hasDhikr: false,
                          hasReading: false,
                          hasDua: false,
                          child: headerRow,
                        )
                      : headerRow,
                  const SizedBox(height: AppSpacing.sm),
                  emptyBox,
                  const SizedBox(height: AppSpacing.sm),
                  isFirstVisible
                      ? RoutineShowcase.buildTarget(
                          context,
                          key: RoutineShowcase.addTaskKey,
                          hasAmal: false,
                          hasDhikr: false,
                          hasReading: false,
                          hasDua: false,
                          child: addBtn,
                        )
                      : addBtn,
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoutineSlotSection extends ConsumerWidget {
  const _RoutineSlotSection({
    required this.summary,
    required this.isLast,
    required this.isFirstVisible,
  });

  final RoutineSlotSummary summary;
  final bool isLast;
  final bool isFirstVisible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final items = summary.items;
    bool hasAmal = false;
    bool hasDhikr = false;
    bool hasReading = false;
    bool hasDua = false;

    bool isDua(TrackerItem item) {
      final metaRaw = item.metadataJson;
      if (metaRaw == null || metaRaw.isEmpty) return false;
      try {
        final meta = jsonDecode(metaRaw);
        return meta['source'] == 'dua';
      } catch (_) {
        return false;
      }
    }

    for (final progress in items) {
      final item = progress.item;
      final sec = item.section.toLowerCase().trim();
      final isD = isDua(item);
      if ((sec == 'daily_amal' || sec == 'amal' || sec == 'dailyamal') &&
          !isD) {
        hasAmal = true;
      } else if (sec == 'dhikr') {
        hasDhikr = true;
      } else if (sec == 'reading') {
        hasReading = true;
      } else if (isD) {
        hasDua = true;
      }
    }

    Widget wrapWithShowcaseIfNeeded(
      RoutineItemProgress progress,
      Widget cardChild,
    ) {
      if (!isFirstVisible) return cardChild;

      final firstAmalIndex = summary.items.indexWhere((x) {
        final s = x.item.section.toLowerCase().trim();
        final isD = isDua(x.item);
        return (s == 'daily_amal' || s == 'amal' || s == 'dailyamal') && !isD;
      });

      final firstDhikrIndex = summary.items.indexWhere((x) {
        return x.item.section.toLowerCase().trim() == 'dhikr';
      });

      final firstReadingIndex = summary.items.indexWhere((x) {
        return x.item.section.toLowerCase().trim() == 'reading';
      });

      final firstDuaIndex = summary.items.indexWhere((x) {
        return isDua(x.item);
      });

      final itemIndexInList = summary.items.indexOf(progress);

      if (itemIndexInList == firstAmalIndex) {
        return RoutineShowcase.buildTarget(
          context,
          key: RoutineShowcase.routineAmalKey,
          hasAmal: hasAmal,
          hasDhikr: hasDhikr,
          hasReading: hasReading,
          hasDua: hasDua,
          child: cardChild,
        );
      } else if (itemIndexInList == firstDhikrIndex) {
        return RoutineShowcase.buildTarget(
          context,
          key: RoutineShowcase.routineDhikrKey,
          hasAmal: hasAmal,
          hasDhikr: hasDhikr,
          hasReading: hasReading,
          hasDua: hasDua,
          child: cardChild,
        );
      } else if (itemIndexInList == firstReadingIndex) {
        return RoutineShowcase.buildTarget(
          context,
          key: RoutineShowcase.routineReadingKey,
          hasAmal: hasAmal,
          hasDhikr: hasDhikr,
          hasReading: hasReading,
          hasDua: hasDua,
          child: cardChild,
        );
      } else if (itemIndexInList == firstDuaIndex) {
        return RoutineShowcase.buildTarget(
          context,
          key: RoutineShowcase.routineDuaKey,
          hasAmal: hasAmal,
          hasDhikr: hasDhikr,
          hasReading: hasReading,
          hasDua: hasDua,
          child: cardChild,
        );
      }

      return cardChild;
    }

    final headerRow = Row(
      children: [
        Expanded(
          child: Text(
            routineSlotLabel(l10n, summary.slot),
            style: textTheme.titleSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.1,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 2,
            vertical: 3,
          ),
          decoration: BoxDecoration(
            color: tokens.primaryAccent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: tokens.primaryAccent.withValues(alpha: 0.18),
            ),
          ),
          child: Text(
            l10n.routineSlotDoneCount(
              AppTimeFormatter.localizeDigits(
                summary.completedCount.toString(),
                l10n.localeName,
              ),
              AppTimeFormatter.localizeDigits(
                summary.totalCount.toString(),
                l10n.localeName,
              ),
            ),
            style: textTheme.labelSmall?.copyWith(
              color: tokens.primaryAccent,
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        ),
      ],
    );

    final listWidget = ReorderableListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      proxyDecorator: (child, index, animation) {
        return Material(type: MaterialType.transparency, child: child);
      },
      onReorder: (oldIndex, newIndex) async {
        if (oldIndex < newIndex) {
          newIndex -= 1;
        }
        if (oldIndex == newIndex) return;

        final items = List<RoutineItemProgress>.from(summary.items);
        final item = items.removeAt(oldIndex);
        items.insert(newIndex, item);

        final orderedIds = items.map((i) => i.item.id).toList();
        await ref
            .read(trackerRepositoryProvider)
            .reorderRoutineItems(
              slot: summary.slot,
              orderedItemIds: orderedIds,
            );
      },
      children: [
        for (var i = 0; i < summary.items.length; i++)
          Padding(
            key: ValueKey(summary.items[i].item.id),
            padding: EdgeInsets.only(
              bottom: i < summary.items.length - 1 ? AppSpacing.sm : 0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: wrapWithShowcaseIfNeeded(
                    summary.items[i],
                    _RoutineItemCard(
                      progressData: summary.items[i],
                      slot: summary.slot,
                      onRemove: () async {
                        final confirm = await showPremiumConfirmDialog(
                          context: context,
                          title: l10n.removeFromRoutine,
                          content: l10n.removeFromRoutineConfirm,
                          cancelText: l10n.cancel,
                          confirmText: l10n.removeFromRoutine,
                        );
                        if (confirm != true) return;

                        final item = summary.items[i].item;

                        await ref
                            .read(trackerRepositoryProvider)
                            .removeTrackerItemRoutineSlot(
                              trackerItemId: item.id,
                              slot: summary.slot,
                            );

                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).clearSnackBars();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.routineSlotRemoved),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                ReorderableDragStartListener(
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.sm,
                      right: AppSpacing.xs,
                    ),
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.3,
                      ),
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    final addBtn = TextButton.icon(
      onPressed: () => showAddToRoutineSheet(context, summary.slot),
      icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
      label: Text(l10n.assignRoutineSlotHint),
      style: TextButton.styleFrom(
        foregroundColor: tokens.primaryAccent,
        visualDensity: VisualDensity.compact,
      ),
    );

    return Stack(
      children: [
        if (!isLast)
          Positioned(
            top: 38,
            bottom: -AppSpacing.md, // Stretch to the next item
            left: 19 - 1, // Center of the 38px badge
            child: Container(
              width: 2,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tokens.primaryAccent.withValues(alpha: 0.4),
                    tokens.borderColor.withValues(alpha: 0.05),
                  ],
                ),
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PremiumRoundIconBadge(
              icon: routineSlotIcon(summary.slot),
              accent: tokens.primaryAccent,
              size: 38,
              iconSize: 18,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  isFirstVisible
                      ? RoutineShowcase.buildTarget(
                          context,
                          key: RoutineShowcase.slotHeaderKey,
                          hasAmal: hasAmal,
                          hasDhikr: hasDhikr,
                          hasReading: hasReading,
                          hasDua: hasDua,
                          child: headerRow,
                        )
                      : headerRow,
                  const SizedBox(height: AppSpacing.md),
                  listWidget,
                  const SizedBox(height: AppSpacing.sm),
                  isFirstVisible
                      ? RoutineShowcase.buildTarget(
                          context,
                          key: RoutineShowcase.addTaskKey,
                          hasAmal: hasAmal,
                          hasDhikr: hasDhikr,
                          hasReading: hasReading,
                          hasDua: hasDua,
                          child: addBtn,
                        )
                      : addBtn,
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoutineItemCard extends ConsumerWidget {
  const _RoutineItemCard({
    required this.progressData,
    required this.slot,
    required this.onRemove,
  });

  final RoutineItemProgress progressData;
  final RoutineSlot slot;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final item = progressData.item;
    final sectionColor = _sectionColor(tokens, item.section);
    final isDone = progressData.isComplete;
    final categoryChip = _buildCategoryChip(
      context,
      item,
      tokens,
      l10n,
      Theme.of(context),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: isDone
              ? sectionColor.withValues(alpha: 0.22)
              : tokens.borderColor,
          width: 1,
        ),
        boxShadow: isDone
            ? null
            : [
                BoxShadow(
                  color: tokens.shadowColor.withValues(alpha: 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(tokens.cardRadius - 1),
          onTap: () async {
            final metadataRaw = item.metadataJson;
            if (metadataRaw != null && metadataRaw.isNotEmpty) {
              try {
                final metadata = jsonDecode(metadataRaw);
                if (metadata['source'] == 'dua' && metadata['duaId'] != null) {
                  final duaId = metadata['duaId'];
                  final db = ref.read(appDatabaseProvider);
                  final entry = await (db.select(
                    db.duaEntries,
                  )..where((e) => e.id.equals(duaId))).getSingleOrNull();

                  if (entry != null && context.mounted) {
                    showDuaDetailSheet(context, entry, null, null, null);
                  }
                }
              } catch (_) {}
            }
          },
          child: Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: sectionColor, width: 4)),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Section icon badge
                PremiumRoundIconBadge(
                  icon: _iconForKey(item.iconKey),
                  accent: sectionColor,
                  size: 32,
                  iconSize: 16,
                ),
                const SizedBox(width: AppSpacing.sm),

                // Item details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              item.title,
                              style: textTheme.bodyMedium?.copyWith(
                                color: isDone
                                    ? colorScheme.onSurfaceVariant.withValues(
                                        alpha: 0.65,
                                      )
                                    : colorScheme.onSurface,
                                fontWeight: FontWeight.w700,
                                decoration: isDone
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          if (item.reminderEnabled) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              Icons.notifications_active_outlined,
                              color: tokens.primaryAccent.withValues(
                                alpha: 0.7,
                              ),
                              size: 14,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      // Chips/Metadata row
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: 4,
                        alignment: WrapAlignment.start,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          // ignore: use_null_aware_elements
                          if (categoryChip != null) categoryChip,

                          // Status text
                          Text(
                            categoryChip != null
                                ? '• ${_statusText(context, progressData, slot, l10n)}'
                                : _statusText(
                                    context,
                                    progressData,
                                    slot,
                                    l10n,
                                  ),
                            style: textTheme.labelSmall?.copyWith(
                              color: isDone
                                  ? tokens.successColor
                                  : tokens.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),

                // Compact action button
                _buildActionButton(
                  context,
                  ref,
                  tokens,
                  colorScheme,
                  textTheme,
                  slot,
                ),

                // Overflow / remove menu
                PopupMenuButton<String>(
                  tooltip: l10n.moreOptions,
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                    size: 20,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    maxWidth: 200,
                  ),
                  onSelected: (value) {
                    if (value == 'remove') {
                      onRemove();
                    }
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 'remove',
                      child: Row(
                        children: [
                          Icon(
                            Icons.remove_circle_outline_rounded,
                            color: colorScheme.error,
                            size: 18,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            l10n.removeFromRoutine,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    WidgetRef ref,
    AppThemeTokens tokens,
    ColorScheme colorScheme,
    TextTheme textTheme,
    RoutineSlot slot,
  ) {
    final item = progressData.item;
    final section = item.section.toLowerCase().trim();
    final isDone = progressData.isComplete;
    final sectionColor = _sectionColor(tokens, item.section);

    if (section == 'daily_amal' ||
        section == 'amal' ||
        section == 'dailyamal') {
      return IconButton(
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        icon: Icon(
          isDone
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: isDone
              ? sectionColor
              : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
          size: 24,
        ),
        onPressed: () async {
          await ref
              .read(trackerRepositoryProvider)
              .setDailyAmalCompletion(
                trackerItemId: item.id,
                date: DateTime.now(),
                isCompleted: !isDone,
              );
        },
      );
    }

    if (section == 'dhikr') {
      return _DhikrActionButton(
        item: item,
        progressData: progressData,
        slot: slot,
        sectionColor: sectionColor,
        textTheme: textTheme,
      );
    }

    if (section == 'reading') {
      return IconButton(
        onPressed: () => showReadingLogSheet(
          context,
          DateTime.now(),
          item,
          progressData.readingLog,
          null,
          slot,
        ),
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        icon: Icon(Icons.edit_note_rounded, color: sectionColor, size: 24),
      );
    }

    if (section == 'reflection' || section == 'gunah') {
      return IconButton(
        onPressed: () => showReflectionLogSheet(
          context,
          DateTime.now(),
          item,
          progressData.gunahLog,
        ),
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        icon: Icon(Icons.rate_review_rounded, color: sectionColor, size: 22),
      );
    }

    // Default or other complex types: show progress ring/indicator
    if (isDone) {
      return Icon(Icons.check_circle_rounded, color: sectionColor, size: 24);
    } else if (progressData.progress > 0) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          value: progressData.progress,
          strokeWidth: 3,
          color: sectionColor,
          backgroundColor: sectionColor.withValues(alpha: 0.15),
        ),
      );
    } else {
      return Icon(
        Icons.radio_button_unchecked_rounded,
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
        size: 24,
      );
    }
  }

  String _statusText(
    BuildContext context,
    RoutineItemProgress progressData,
    RoutineSlot slot,
    AppLocalizations l10n,
  ) {
    final item = progressData.item;
    final section = item.section.toLowerCase().trim();

    if (section == 'dhikr') {
      final comp = progressData.completedCount?.toInt() ?? 0;
      final target = progressData.targetCount?.toInt() ?? 0;
      final sessionTarget = getSessionTargetForSlot(item, slot)?.toInt();

      String text = '';
      if (sessionTarget != null && sessionTarget > 0) {
        final sessionCount = progressData.sessionCounts?[slot.value] ?? 0;
        final localizedSessionProgress = AppTimeFormatter.localizeDigits(
          '$sessionCount/$sessionTarget',
          l10n.localeName,
        );
        text = '${l10n.routineSessionProgress(localizedSessionProgress)} ';
        if (target > 0) {
          final localizedOverallProgress = AppTimeFormatter.localizeDigits(
            '$comp/$target',
            l10n.localeName,
          );
          text += '(${l10n.routineOverallProgress(localizedOverallProgress)})';
        } else {
          text +=
              '(${AppTimeFormatter.localizeDigits(comp.toString(), l10n.localeName)})';
        }
        return text;
      }

      if (target > 0) {
        return AppTimeFormatter.localizeDigits(
          '$comp/$target',
          l10n.localeName,
        );
      }
      return progressData.isComplete
          ? l10n.routineItemDone
          : l10n.routineItemPending;
    }

    if (section == 'reading') {
      final comp = progressData.completedCount ?? 0.0;
      final target = progressData.targetCount ?? 0.0;
      final sessionTarget = getSessionTargetForSlot(item, slot);
      final rawUnit = progressData.unit;
      final unitLabel = rawUnit != null
          ? readingUnitFromValue(rawUnit).label(l10n)
          : l10n.pages;

      if (sessionTarget != null && sessionTarget > 0) {
        final sessionCount = progressData.sessionValues?[slot.value] ?? 0.0;
        final localizedSessionProgress = AppTimeFormatter.localizeDigits(
          '${numberText(sessionCount)}/${numberText(sessionTarget)}',
          l10n.localeName,
        );
        String text =
            '${l10n.routineSessionProgress(localizedSessionProgress)} ';
        if (target > 0) {
          final localizedOverallProgress = AppTimeFormatter.localizeDigits(
            '${numberText(comp)}/${numberText(target)}',
            l10n.localeName,
          );
          text +=
              '(${l10n.routineOverallProgress(localizedOverallProgress)}) $unitLabel';
        } else {
          text +=
              '(${AppTimeFormatter.localizeDigits(numberText(comp), l10n.localeName)}) $unitLabel';
        }
        return text;
      }

      if (target > 0) {
        return '${AppTimeFormatter.localizeDigits('${numberText(comp)}/${numberText(target)}', l10n.localeName)} $unitLabel';
      }
      return progressData.isComplete
          ? l10n.routineItemDone
          : l10n.routineItemPending;
    }

    if (section == 'reflection' || section == 'gunah') {
      final statusVal = progressData.reflectionStatus;
      if (statusVal == null) {
        return l10n.routineItemPending;
      }
      final status = GunahStatus.values.firstWhere(
        (s) => s.value == statusVal,
        orElse: () => GunahStatus.notMarked,
      );
      return switch (status) {
        GunahStatus.cleanDay => l10n.cleanDay,
        GunahStatus.resisted => l10n.resisted,
        GunahStatus.struggled => l10n.struggled,
        GunahStatus.repented => l10n.repented,
        GunahStatus.needsReflection => l10n.needsReflection,
        GunahStatus.notMarked => l10n.routineItemPending,
      };
    }

    return progressData.isComplete
        ? l10n.routineItemDone
        : l10n.routineItemPending;
  }

  Widget? _buildCategoryChip(
    BuildContext context,
    TrackerItem item,
    AppThemeTokens tokens,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    final section = item.section.toLowerCase().trim();
    if (section == 'reading') {
      final type = inferReadingTypeForItem(item: item);
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: tokens.textMuted.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: tokens.borderColor.withValues(alpha: 0.3),
            width: 0.5,
          ),
        ),
        child: Text(
          type.label(l10n),
          style: theme.textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 10,
          ),
        ),
      );
    }

    if (section == 'reflection' || section == 'gunah') {
      Map<String, dynamic> metadata = {};
      if (item.metadataJson != null && item.metadataJson!.isNotEmpty) {
        try {
          metadata = jsonDecode(item.metadataJson!) as Map<String, dynamic>;
        } catch (_) {}
      }
      final modeStr =
          (metadata['reflectionMode'] ?? metadata['mode']) as String?;
      if (modeStr != null) {
        final mode = _parseReflectionMode(modeStr);
        final localizedMode = _modeLabel(l10n, mode);
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: tokens.textMuted.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: tokens.borderColor.withValues(alpha: 0.3),
              width: 0.5,
            ),
          ),
          child: Text(
            localizedMode,
            style: theme.textTheme.labelSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        );
      }
    }
    return null;
  }

  ReflectionMode _parseReflectionMode(String? modeStr) {
    return ReflectionMode.fromValue(modeStr);
  }

  String _modeLabel(AppLocalizations l10n, ReflectionMode mode) {
    return switch (mode) {
      ReflectionMode.selfControl => l10n.reflectionModeSelfControl,
      ReflectionMode.habitResistance => l10n.reflectionModeHabitResistance,
      ReflectionMode.repentance => l10n.reflectionModeRepentance,
      ReflectionMode.gratitude => l10n.reflectionModeGratitude,
      ReflectionMode.dailyReview => l10n.reflectionModeDailyReview,
      ReflectionMode.custom => l10n.reflectionModeCustom,
    };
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

  IconData _iconForKey(String key) {
    return switch (key) {
      'checklist' => Icons.check_circle_outline_rounded,
      'repeat' => Icons.repeat_rounded,
      'menu_book' => Icons.menu_book_rounded,
      'lock' => Icons.lock_outline_rounded,
      'fingerprint' => Icons.fingerprint_rounded,
      'favorite' => Icons.favorite_rounded,
      'auto_awesome' => Icons.auto_awesome_rounded,
      _ => Icons.task_alt_rounded,
    };
  }
}

class _DhikrActionButton extends ConsumerStatefulWidget {
  const _DhikrActionButton({
    required this.item,
    required this.progressData,
    required this.slot,
    required this.sectionColor,
    required this.textTheme,
  });

  final TrackerItem item;
  final RoutineItemProgress progressData;
  final RoutineSlot slot;
  final Color sectionColor;
  final TextTheme textTheme;

  @override
  ConsumerState<_DhikrActionButton> createState() => _DhikrActionButtonState();
}

class _DhikrActionButtonState extends ConsumerState<_DhikrActionButton> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      _submit(_controller.text);
    }
  }

  bool _submitting = false;

  Future<void> _submit(String value) async {
    final raw = value.trim();
    if (raw.isEmpty || _submitting) return;

    _submitting = true;
    _controller.clear();

    try {
      final normalized = AppNumberFormatter.normalizeDigits(raw);
      final val = int.tryParse(normalized);

      if (val != null && val > 0) {
        final sessionTarget =
            getSessionTargetForSlot(widget.item, widget.slot)?.toInt() ?? 0;
        final overallTarget =
            widget.progressData.targetCount?.toInt() ??
            widget.item.targetValue?.toInt() ??
            0;

        int current;
        int target;

        if (sessionTarget > 0) {
          current = widget.progressData.sessionCounts?[widget.slot.value] ?? 0;
          target = sessionTarget;
        } else {
          current = widget.progressData.completedCount?.toInt() ?? 0;
          target = overallTarget;
        }

        int nextCount = current + val;
        if (target > 0) {
          nextCount = nextCount.clamp(0, target);
        }

        final delta = nextCount - current;
        if (delta > 0) {
          await ref
              .read(trackerRepositoryProvider)
              .addDhikrCount(
                trackerItemId: widget.item.id,
                date: DateTime.now(),
                amount: delta,
                targetCount: overallTarget == 0 ? null : overallTarget,
                routineSlot: widget.slot,
              );
        }
      }
    } finally {
      if (mounted) {
        _submitting = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 28,
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        keyboardType: const TextInputType.numberWithOptions(
          signed: false,
          decimal: false,
        ),
        textInputAction: TextInputAction.done,
        textAlign: TextAlign.center,
        style: widget.textTheme.labelMedium?.copyWith(
          color: widget.sectionColor,
          fontWeight: FontWeight.bold,
        ),
        decoration: InputDecoration(
          hintText: '+#',
          hintStyle: widget.textTheme.labelMedium?.copyWith(
            color: widget.sectionColor.withValues(alpha: 0.5),
          ),
          contentPadding: EdgeInsets.zero,
          filled: true,
          fillColor: widget.sectionColor.withValues(alpha: 0.08),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: BorderSide(
              color: widget.sectionColor.withValues(alpha: 0.15),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: BorderSide(
              color: widget.sectionColor.withValues(alpha: 0.15),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: BorderSide(color: widget.sectionColor),
          ),
        ),
        onSubmitted: _submit,
      ),
    );
  }
}
