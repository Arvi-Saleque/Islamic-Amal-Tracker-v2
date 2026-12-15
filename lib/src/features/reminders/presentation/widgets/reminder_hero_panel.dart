import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/reminders_providers.dart';
import 'reminder_digit_formatter.dart';
import 'reminder_schedule_helpers.dart';

class ReminderHeroPanel extends StatelessWidget {
  const ReminderHeroPanel({
    required this.activeCount,
    required this.todayCount,
    required this.notificationsEnabled,
    required this.hasExactAlarm,
    required this.onNewReminder,
    required this.onQuickPresets,
    this.nextReminder,
    super.key,
  });

  final int activeCount;
  final int todayCount;
  final bool notificationsEnabled;
  final bool hasExactAlarm;
  final ReminderOccurrence? nextReminder;
  final VoidCallback onNewReminder;
  final VoidCallback onQuickPresets;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.settingsAccent;
    final gold = tokens.primaryAccent;

    return PremiumNoorCard(
      accent: gold,
      backgroundIcon: Icons.notifications_active_rounded,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.noorReminderHub,
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      localizeReminderDigits(
                        l10n.remindersActiveToday(todayCount),
                        l10n.localeName,
                      ),
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      height: 2,
                      width: 72,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            gold.withValues(alpha: 0.7),
                            accent.withValues(alpha: 0.2),
                            Colors.transparent,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _StatusPill(
                          icon: Icons.notifications_active_rounded,
                          label: l10n.activeReminders,
                          value: localizeReminderCount(
                            activeCount,
                            l10n.localeName,
                          ),
                          accent: accent,
                        ),
                        _StatusPill(
                          icon: notificationsEnabled
                              ? Icons.check_circle_rounded
                              : Icons.notifications_off_rounded,
                          label: notificationsEnabled
                              ? l10n.notificationsReady
                              : l10n.notificationsBlocked,
                          accent: notificationsEnabled
                              ? tokens.successColor
                              : tokens.dangerColor,
                        ),
                        _StatusPill(
                          icon: hasExactAlarm
                              ? Icons.alarm_on_rounded
                              : Icons.alarm_off_rounded,
                          label: hasExactAlarm
                              ? l10n.alarmsPrecise
                              : l10n.alarmsInexact,
                          accent: hasExactAlarm
                              ? tokens.successColor
                              : tokens.warningColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: gold.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: gold.withValues(alpha: 0.35)),
                  boxShadow: context.lightShadows([
                    BoxShadow(
                      color: gold.withValues(alpha: 0.2),
                      blurRadius: 14,
                      spreadRadius: 0,
                    ),
                  ]),
                ),
                child: Icon(
                  Icons.notifications_active_rounded,
                  color: gold,
                  size: 28,
                ),
              ),
            ],
          ),
          if (nextReminder != null) ...[
            const SizedBox(height: AppSpacing.lg),
            _NextMiniPreview(occurrence: nextReminder!, accent: accent),
          ],
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: PremiumPillButton(
                  label: l10n.newReminder,
                  leadingIcon: Icons.add_rounded,
                  accentColor: accent,
                  onPressed: onNewReminder,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: PremiumPillButton(
                  label: l10n.quickPresets,
                  leadingIcon: Icons.auto_awesome_rounded,
                  accentColor: gold,
                  onPressed: onQuickPresets,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.label,
    required this.accent,
    this.value,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: tokens.elevatedCardBackground,
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: accent),
          const SizedBox(width: 4),
          if (value != null) ...[
            Text(
              value!,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextMiniPreview extends StatelessWidget {
  const _NextMiniPreview({required this.occurrence, required this.accent});

  final ReminderOccurrence occurrence;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final reminder = occurrence.rule;
    // The app's 12-hour style, not the phone's 24-hour setting.
    final exactTimeStr = AppTimeFormatter.formatDateTime(
      occurrence.scheduledTime,
      l10n.localeName,
    );

    final schedule = localizeReminderDigits(
      l10n.nextAtTime(exactTimeStr),
      l10n.localeName,
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.elevatedCardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ]),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              ignoring: true,
              child: Container(
                width: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [accent, accent.withValues(alpha: 0.4)],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.access_time_filled_rounded,
                    size: 18,
                    color: accent,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.nextReminder,
                          style: TextStyle(
                            color: accent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          getLocalizedReminderTitle(
                            context,
                            reminder.titleKey,
                            reminder.title,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (schedule.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            schedule,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
