import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../sheets/log_reflection_sheet.dart';
import '../utils/reflection_note_helper.dart';
import '../utils/gratitude_note_helper.dart';
import 'reflection_item_menu.dart';
import 'status_pill.dart';
import '../../../../../core/database/routine_time_key.dart';
import '../../../../routines/presentation/widgets/routine_slot_chip.dart';

class ReflectionItemCard extends StatelessWidget {
  const ReflectionItemCard({
    required this.date,
    required this.item,
    required this.log,
    required this.category,
    required this.reminder,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final GunahLog? log;
  final TrackerCategory? category;
  final ReminderRule? reminder;

  Map<String, dynamic> _decodeMetadata(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return {};
  }

  String _reflectionModeLabel(AppLocalizations l10n, ReflectionMode mode) {
    return switch (mode) {
      ReflectionMode.selfControl => l10n.reflectionModeSelfControl,
      ReflectionMode.habitResistance => l10n.reflectionModeHabitResistance,
      ReflectionMode.repentance => l10n.reflectionModeRepentance,
      ReflectionMode.gratitude => l10n.reflectionModeGratitude,
      ReflectionMode.dailyReview => l10n.reflectionModeDailyReview,
      ReflectionMode.custom => l10n.reflectionModeCustom,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    final status = reflectionStatusFromValue(log?.status);
    final parsedSlot = RoutineTimeKey.firstFromValue(item.routineSlot);
    final meta = _decodeMetadata(item.metadataJson);
    final modeRaw = meta['reflectionMode'] as String?;
    final mode = modeRaw != null ? ReflectionMode.fromValue(modeRaw) : null;
    final isGratitude = mode == ReflectionMode.gratitude;

    final hasPrivateNote = isGratitude
        ? GratitudeNoteHelper.hasAnySavedGratitudeDetail(log?.note)
        : ReflectionNoteHelper.hasAnySavedReflectionDetail(log?.note);

    return PremiumCard(
      onTap: () => showReflectionLogSheet(context, date, item, log),
      padding: const EdgeInsets.all(AppSpacing.md),
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: icon + title + menu
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: tokens.reflectionAccent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.psychology_alt_rounded,
                  color: tokens.reflectionAccent,
                  size: 16,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  item.title,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (hasPrivateNote) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_rounded,
                        size: 10,
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.privateNoteSaved,
                        style: textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.8,
                          ),
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              ReflectionItemMenu(item: item, reminder: reminder),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Middle row: chips for category/mode/routine/reminder
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Chip(
                label: category?.name ?? l10n.reflection,
                color: colorScheme.onSurfaceVariant,
                icon: Icons.folder_outlined,
              ),
              if (mode != null)
                _Chip(
                  label: _reflectionModeLabel(l10n, mode),
                  color: colorScheme.secondary,
                  icon: Icons.adjust_rounded,
                ),
              if (parsedSlot != null)
                RoutineSlotChip(
                  time: parsedSlot,
                  accentColor: tokens.reflectionAccent,
                ),
              if (item.reminderEnabled)
                Icon(
                  Icons.notifications_active_outlined,
                  size: AppIconSizes.sm,
                  color: tokens.reflectionAccent,
                ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          // Bottom row: status + action button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (isGratitude)
                _GratitudeStatusPill(
                  isLogged: log != null && status != GunahStatus.notMarked,
                )
              else
                StatusPill(status: status),
              FilledButton.tonal(
                onPressed: () =>
                    showReflectionLogSheet(context, date, item, log),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.reflectionAccent.withValues(
                    alpha: 0.12,
                  ),
                  foregroundColor: tokens.reflectionAccent,
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                ),
                child: Text(
                  isGratitude
                      ? (log == null || status == GunahStatus.notMarked
                            ? l10n.logGratitude
                            : l10n.updateProgress)
                      : (status == GunahStatus.notMarked
                            ? l10n.logReflection
                            : l10n.updateProgress),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GratitudeStatusPill extends StatelessWidget {
  const _GratitudeStatusPill({required this.isLogged});
  final bool isLogged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    final Color bg = isLogged
        ? colorScheme.primary.withValues(alpha: 0.12)
        : Colors.transparent;
    final Color fg = isLogged ? colorScheme.primary : colorScheme.outline;
    final Border? border = isLogged
        ? null
        : Border.all(color: colorScheme.outlineVariant);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: border,
      ),
      child: Text(
        isLogged ? l10n.logged : l10n.notMarked,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color, required this.icon});

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }
}
