import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';

class ReminderMetricDock extends StatelessWidget {
  const ReminderMetricDock({
    required this.activeCount,
    required this.todayCount,
    required this.prayerLinkedCount,
    required this.customCount,
    super.key,
  });

  final int activeCount;
  final int todayCount;
  final int prayerLinkedCount;
  final int customCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmall = constraints.maxWidth < 430;

        if (isSmall) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _MetricCapsule(
                      icon: Icons.notifications_active_rounded,
                      label: l10n.activeReminders,
                      value: activeCount.toString(),
                      accent: tokens.settingsAccent,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _MetricCapsule(
                      icon: Icons.today_rounded,
                      label: l10n.scheduledToday,
                      value: todayCount.toString(),
                      accent: tokens.amal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _MetricCapsule(
                      icon: Icons.mosque_rounded,
                      label: l10n.prayerLinked,
                      value: prayerLinkedCount.toString(),
                      accent: tokens.prayer,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _MetricCapsule(
                      icon: Icons.label_rounded,
                      label: l10n.custom,
                      value: customCount.toString(),
                      accent: tokens.primaryAccent,
                    ),
                  ),
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(
              child: _MetricCapsule(
                icon: Icons.notifications_active_rounded,
                label: l10n.activeReminders,
                value: activeCount.toString(),
                accent: tokens.settingsAccent,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _MetricCapsule(
                icon: Icons.today_rounded,
                label: l10n.scheduledToday,
                value: todayCount.toString(),
                accent: tokens.amal,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _MetricCapsule(
                icon: Icons.mosque_rounded,
                label: l10n.prayerLinked,
                value: prayerLinkedCount.toString(),
                accent: tokens.prayer,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _MetricCapsule(
                icon: Icons.label_rounded,
                label: l10n.custom,
                value: customCount.toString(),
                accent: tokens.primaryAccent,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MetricCapsule extends StatelessWidget {
  const _MetricCapsule({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.md,
        horizontal: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft ?? tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              fontFamily: 'HindSiliguri',
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
