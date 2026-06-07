import 'package:flutter/material.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/today_reminder_occurrences.dart';
import 'reminder_schedule_helpers.dart';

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
        title: l10n.nextReminder,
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
    final time = TimeOfDay.fromDateTime(next.triggerAt).format(context);
    final remaining = formatReminderRelativeTime(l10n, next.remaining);
    final delivery = formatReminderDeliveryLabel(l10n, next.deliveryMode);
    final definition = formatReminderRuleDefinitionSummary(context, rule);

    final Color badgeColor = switch (next.deliveryMode) {
      DeliveryMode.silentNotification => tokens.textSecondary,
      DeliveryMode.gentleBeep => tokens.warningColor,
      DeliveryMode.strongAlarm => tokens.dangerColor,
    };

    return _NextReminderShell(
      accent: accent,
      icon: _iconForTarget(targetType),
      title: l10n.nextReminder,
      trailing: _FocusDeliveryBadge(label: delivery, accent: badgeColor),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                time,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '($remaining)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          if (definition.isNotEmpty)
            Text(
              definition,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: tokens.textSecondary, fontSize: 12),
            ),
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
    required this.title,
    required this.child,
    this.trailing,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(tokens.cardRadius);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  tokens.cardBackground,
                  Color.alphaBlend(
                    accent.withValues(alpha: 0.08),
                    tokens.cardBackground,
                  ),
                ]
              : [
                  tokens.cardBackground,
                  Color.alphaBlend(
                    accent.withValues(alpha: 0.04),
                    tokens.cardBackground,
                  ),
                ],
        ),
        borderRadius: radius,
        border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.15 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumRoundIconBadge(
            icon: icon,
            accent: accent,
            size: 42,
            iconSize: 22,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(tokens.pillRadius),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.26),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            title.toUpperCase(),
                            style: TextStyle(
                              color: accent,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // ignore: use_null_aware_elements
                    if (trailing != null) trailing as Widget,
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                child,
              ],
            ),
          ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(context.tokens.pillRadius),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: accent,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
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
