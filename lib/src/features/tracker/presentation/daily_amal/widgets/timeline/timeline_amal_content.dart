import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../../../../routines/presentation/widgets/routine_slot_chip.dart';
import '../../utils/daily_amal_l10n_helper.dart';
import 'timeline_amal_menu_button.dart';
import 'timeline_amal_status_badge.dart';
import '../../../../../../core/database/routine_time_key.dart';
import '../../../widgets/arabic_name.dart';
import '../../../../../dua/utils/dua_item_title.dart';

class TimelineAmalContent extends ConsumerStatefulWidget {
  const TimelineAmalContent({
    required this.item,
    required this.category,
    required this.isCompleted,
    required this.icon,
    required this.onTap,
    required this.onLongPress,
    required this.onEdit,
    required this.onReminder,
    required this.onAssignToRoutine,
    required this.onRemove,
    super.key,
  });

  final TrackerItem item;
  final TrackerCategory? category;
  final bool isCompleted;
  final IconData icon;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onEdit;
  final VoidCallback? onReminder;
  final VoidCallback? onAssignToRoutine;
  final VoidCallback? onRemove;

  @override
  ConsumerState<TimelineAmalContent> createState() =>
      _TimelineAmalContentState();
}

class _TimelineAmalContentState extends ConsumerState<TimelineAmalContent> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    // A dua from the dua book shows its name in the app's language.
    final itemTitle = duaAwareItemTitle(context, ref, widget.item);
    final itemNote = duaAwareItemDescription(context, ref, widget.item);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: GestureDetector(
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          onTap: widget.onTap == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  widget.onTap!();
                },
          onLongPress: widget.onLongPress == null
              ? null
              : () {
                  HapticFeedback.mediumImpact();
                  widget.onLongPress!();
                },
          child: AnimatedScale(
            scale: _isPressed ? 0.96 : 1.0,
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: widget.isCompleted
                    ? [
                        BoxShadow(
                          color: tokens.amal.withValues(alpha: 0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : [],
              ),
              child: PremiumCard(
                selected: widget.isCompleted,
                accent: tokens.amal,
                padding: const EdgeInsets.all(AppSpacing.md),
                onTap:
                    null, // Tap handled by outer GestureDetector for tactile effect
                child: Row(
                  children: [
                    AnimatedRotation(
                      turns: widget.isCompleted ? 0.04 : 0.0,
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.elasticOut,
                      child: AnimatedScale(
                        scale: widget.isCompleted ? 1.06 : 1.0,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutBack,
                        child: PremiumRoundIconBadge(
                          icon: widget.icon,
                          accent: tokens.amal,
                          size: AppIconSizes.badge,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                            style: textTheme.titleMedium!.copyWith(
                              color: widget.isCompleted
                                  ? colorScheme.onSurface.withValues(alpha: 0.5)
                                  : colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                              decoration: widget.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: tokens.amal,
                            ),
                            child: ArabicAwareName(
                              DailyAmalL10nHelper.localizeItemTitle(
                                context,
                                itemTitle,
                              ),
                              note: itemNote,
                              accent: tokens.amal,
                              maxLines:
                                  hasArabicText(itemTitle) ? 3 : null,
                              overflow: hasArabicText(itemTitle)
                                  ? TextOverflow.ellipsis
                                  : null,
                            ),
                          ),
                          if ((itemNote ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                              style: textTheme.bodySmall!.copyWith(
                                color: widget.isCompleted
                                    ? colorScheme.onSurfaceVariant.withValues(
                                        alpha: 0.4,
                                      )
                                    : colorScheme.onSurfaceVariant,
                                height: AppLineHeights.normal,
                              ),
                              child: Text(
                                _truncateWords(
                                  itemNote!.trim(),
                                  10,
                                ),
                              ),
                            ),
                          ],
                          if ((widget.category?.name ?? '').isNotEmpty ||
                              widget.item.reminderEnabled ||
                              (widget.item.routineSlot != null &&
                                  widget.item.routineSlot!.isNotEmpty)) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if ((widget.category?.name ?? '').isNotEmpty)
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                    style: textTheme.bodySmall!.copyWith(
                                      color: widget.isCompleted
                                          ? colorScheme.onSurfaceVariant
                                                .withValues(alpha: 0.5)
                                          : colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    child: Text(
                                      DailyAmalL10nHelper.localizeCategoryName(
                                        context,
                                        widget.category!.name,
                                      ),
                                    ),
                                  ),
                                if (widget.item.reminderEnabled)
                                  AnimatedScale(
                                    scale: widget.isCompleted ? 0.95 : 1.0,
                                    duration: const Duration(milliseconds: 300),
                                    child: Icon(
                                      Icons.notifications_active_outlined,
                                      size: AppIconSizes.sm,
                                      color: widget.isCompleted
                                          ? tokens.amal.withValues(alpha: 0.5)
                                          : tokens.amal,
                                    ),
                                  ),
                                if (widget.item.routineSlot != null &&
                                    widget.item.routineSlot!.isNotEmpty)
                                  AnimatedScale(
                                    scale: widget.isCompleted ? 0.95 : 1.0,
                                    duration: const Duration(milliseconds: 300),
                                    child: Builder(
                                      builder: (ctx) {
                                        final slot =
                                            RoutineTimeKey.firstFromValue(
                                              widget.item.routineSlot,
                                            );
                                        if (slot == null) {
                                          return const SizedBox.shrink();
                                        }
                                        return RoutineSlotChip(
                                          time: slot,
                                          accentColor: widget.isCompleted
                                              ? tokens.amal.withValues(
                                                  alpha: 0.5,
                                                )
                                              : tokens.amal,
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    TimelineAmalStatusBadge(isCompleted: widget.isCompleted),
                    TimelineAmalMenuButton(
                      onEdit: widget.onEdit,
                      onReminder: widget.onReminder,
                      onAssignToRoutine: widget.onAssignToRoutine,
                      onRemove: widget.onRemove,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _truncateWords(String text, int maxWords) {
    if (text.isEmpty) return text;
    final words = text.split(RegExp(r'\s+'));
    if (words.length <= maxWords) return text;
    return '${words.take(maxWords).join(' ')}...';
  }
}
