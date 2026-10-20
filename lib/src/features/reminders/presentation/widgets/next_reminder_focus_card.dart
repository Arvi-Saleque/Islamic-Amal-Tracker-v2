import 'package:flutter/material.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/today_reminder_occurrences.dart';
import 'reminder_schedule_helpers.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';

class NextReminderFocusCard extends StatelessWidget {
  const NextReminderFocusCard({required this.occurrence, super.key});

  final TodayReminderOccurrence? occurrence;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final next = occurrence;

    if (next == null) {
      return _NextReminderShell(
        accent: tokens.textMuted,
        icon: Icons.event_available_rounded,
        child: Text(
          l10n.reminderNoNextReminderToday,
          style: TextStyle(color: tokens.textSecondary, fontSize: 13),
        ),
      );
    }

    final rule = next.rule;
    final targetType = reminderTargetTypeFor(rule);
    final accent = _accentForTarget(targetType, tokens);
    final title = getLocalizedCoreReminderTitle(
      context,
      rule.titleKey,
      rule.title,
    );
    final time = AppTimeFormatter.formatTimeOfDay(
      TimeOfDay.fromDateTime(next.triggerAt),
      Localizations.localeOf(context).languageCode,
    );
    final remaining = formatReminderRelativeTime(l10n, next.remaining);
    final delivery = formatReminderDeliveryLabel(l10n, next.deliveryMode);
    final definition = formatReminderRuleDefinitionSummary(context, rule);

    final Color badgeColor = switch (next.deliveryMode) {
      DeliveryMode.silentNotification => tokens.textSecondary,
      DeliveryMode.gentleBeep => tokens.warningColor,
      DeliveryMode.silentFullScreen => tokens.warningColor,
      DeliveryMode.gentleFullScreen => tokens.warningColor,
      DeliveryMode.strongAlarm => tokens.dangerColor,
    };

    return _NextReminderShell(
      accent: accent,
      icon: _iconForTarget(targetType),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(tokens.pillRadius),
                ),
                child: Text(
                  l10n.nextReminder.toUpperCase(),
                  style: TextStyle(
                    color: accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              _FocusDeliveryBadge(label: delivery, accent: badgeColor),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            time,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 36,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            remaining,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (definition.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: tokens.borderColor.withValues(alpha: 0.1),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: tokens.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      definition,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _accentForTarget(ReminderTargetType targetType, AppThemeTokens tokens) {
    return switch (targetType) {
      ReminderTargetType.trackerItem => tokens.amal,
      ReminderTargetType.duaEntry => tokens.dua,
      ReminderTargetType.prayer => tokens.prayer,
      ReminderTargetType.custom => tokens.settingsAccent,
    };
  }

  IconData _iconForTarget(ReminderTargetType targetType) {
    return switch (targetType) {
      ReminderTargetType.trackerItem => Icons.checklist_rounded,
      ReminderTargetType.duaEntry => Icons.menu_book_rounded,
      ReminderTargetType.prayer => Icons.mosque_rounded,
      ReminderTargetType.custom => Icons.notifications_none_outlined,
    };
  }
}

class _NextReminderShell extends StatelessWidget {
  const _NextReminderShell({
    required this.accent,
    required this.icon,
    required this.child,
  });

  final Color accent;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(
      tokens.cardRadius + 8,
    ); // Extra rounded

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: radius,
        border: Border.all(color: accent.withValues(alpha: 0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.1 : 0.05),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accent, size: 32),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _FocusDeliveryBadge extends StatelessWidget {
  const _FocusDeliveryBadge({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: context.tokens.cardBackground,
        borderRadius: BorderRadius.circular(context.tokens.pillRadius),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.notifications_active_rounded, size: 12, color: accent),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: accent,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

IconData iconFromKey(String? iconKey) {
  return switch (iconKey) {
    'person_rounded' => Icons.person_rounded,
    'mosque_rounded' => Icons.mosque_rounded,
    'school_rounded' => Icons.school_rounded,
    'family_restroom_rounded' => Icons.family_restroom_rounded,
    'account_balance_wallet_rounded' => Icons.account_balance_wallet_rounded,
    'favorite_rounded' => Icons.favorite_rounded,
    'label_rounded' => Icons.label_rounded,
    _ => Icons.notifications_none_outlined,
  };
}
