import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/reminders_providers.dart';
import '../reminder_sheet.dart';
import 'reminder_schedule_helpers.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';

class CoreReminderDock extends ConsumerWidget {
  const CoreReminderDock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final allRulesAsync = ref.watch(allRemindersProvider);

    return allRulesAsync.when(
      data: (rules) {
        final coreRules = rules.where((r) => r.isCore).toList();
        if (coreRules.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Icon(
                    Icons.verified_user_rounded,
                    size: 16,
                    color: tokens.primaryAccent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.coreReminders,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final crossAxisCount = width > 400 ? 2 : 1;
                final cardWidth =
                    (width - (crossAxisCount - 1) * AppSpacing.sm) /
                    crossAxisCount;

                return Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: coreRules.map((rule) {
                    return SizedBox(
                      width: cardWidth,
                      child: _CoreReminderCard(rule: rule),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

class _CoreReminderCard extends ConsumerWidget {
  const _CoreReminderCard({required this.rule});

  final ReminderRule rule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    final targetType = reminderTargetTypeFor(rule);
    final accent = tokens.trackerAccentForToken(
      targetType == ReminderTargetType.prayer ? 'prayer' : 'amal',
    );

    final title = getLocalizedCoreReminderTitle(
      context,
      rule.titleKey,
      rule.title,
    );

    final nextTimeAsync = ref.watch(ruleNextOccurrenceProvider(rule));
    final nextTimeStr = nextTimeAsync.when(
      data: (time) {
        if (time == null) {
          return l10n.notScheduled;
        }
        final isToday = DateUtils.isSameDay(time, DateTime.now());
        final formattedTime = AppTimeFormatter.formatTimeOfDay(
          TimeOfDay.fromDateTime(time),
          Localizations.localeOf(context).languageCode,
        );
        return isToday ? formattedTime : l10n.tomorrowAtTime(formattedTime);
      },
      loading: () => '...',
      error: (_, _) => '---',
    );

    IconData deliveryIcon;
    String deliveryLabel;
    if (rule.deliveryMode == DeliveryMode.strongAlarm.value) {
      deliveryIcon = Icons.alarm_rounded;
      deliveryLabel = formatReminderDeliveryLabel(
        l10n,
        DeliveryMode.strongAlarm,
      );
    } else if (rule.deliveryMode == DeliveryMode.mutedAlarm.value) {
      deliveryIcon = Icons.alarm_off_rounded;
      deliveryLabel = formatReminderDeliveryLabel(
        l10n,
        DeliveryMode.mutedAlarm,
      );
    } else if (rule.deliveryMode == DeliveryMode.gentleBeep.value) {
      deliveryIcon = Icons.notifications_active_rounded;
      deliveryLabel = formatReminderDeliveryLabel(
        l10n,
        DeliveryMode.gentleBeep,
      );
    } else {
      deliveryIcon = Icons.notifications_none_rounded;
      deliveryLabel = formatReminderDeliveryLabel(
        l10n,
        DeliveryMode.silentNotification,
      );
    }

    final defaultIcon = targetType == ReminderTargetType.prayer
        ? Icons.mosque_rounded
        : (rule.titleKey?.contains('azkar') ?? false
              ? Icons.brightness_5_rounded
              : Icons.checklist_rounded);

    return PremiumNoorCard(
      accent: accent,
      backgroundIcon: defaultIcon,
      padding: const EdgeInsets.all(AppSpacing.md),
      compact: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: tokens.elevatedCardBackground,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: tokens.borderStrongColor.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 10,
                      color: tokens.textMuted,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      l10n.coreBadge,
                      style: TextStyle(
                        color: tokens.textMuted,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    showDialog<void>(
                      context: context,
                      barrierDismissible: true,
                      builder: (_) => ReminderSheet(
                        targetType: targetType,
                        targetId: rule.targetId,
                        title: title,
                        accentColor: accent,
                        icon: defaultIcon,
                        note: rule.note,
                        categoryId: rule.categoryId,
                        reminder: rule,
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: tokens.elevatedCardBackground,
                      shape: BoxShape.circle,
                      border: Border.all(color: accent.withValues(alpha: 0.25)),
                    ),
                    child: Icon(Icons.edit_outlined, color: accent, size: 14),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.schedule_rounded,
                size: 11,
                color: tokens.textSecondary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  nextTimeStr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: accent.withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(deliveryIcon, size: 9, color: accent),
                const SizedBox(width: 4),
                Text(
                  deliveryLabel,
                  style: TextStyle(
                    color: accent,
                    fontSize: 8.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
