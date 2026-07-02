import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'reminder_digit_formatter.dart';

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

    return PremiumNoorCard(
      accent: tokens.settingsAccent,
      backgroundIcon: Icons.insights_rounded,
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.lg,
        horizontal: AppSpacing.md,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isSmall = constraints.maxWidth < 430;
          final metrics = [
            _MetricData(
              icon: Icons.notifications_active_rounded,
              label: l10n.activeReminders,
              value: localizeReminderCount(activeCount, l10n.localeName),
              accent: tokens.settingsAccent,
            ),
            _MetricData(
              icon: Icons.today_rounded,
              label: l10n.scheduledToday,
              value: localizeReminderCount(todayCount, l10n.localeName),
              accent: tokens.amal,
            ),
            _MetricData(
              icon: Icons.mosque_rounded,
              label: l10n.prayerLinked,
              value: localizeReminderCount(prayerLinkedCount, l10n.localeName),
              accent: tokens.prayer,
            ),
            _MetricData(
              icon: Icons.label_rounded,
              label: l10n.custom,
              value: localizeReminderCount(customCount, l10n.localeName),
              accent: tokens.primaryAccent,
            ),
          ];

          if (isSmall) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(child: _MetricItem(data: metrics[0])),
                    Container(width: 1, height: 40, color: tokens.dividerColor),
                    Expanded(child: _MetricItem(data: metrics[1])),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Divider(color: tokens.dividerColor, height: 1),
                ),
                Row(
                  children: [
                    Expanded(child: _MetricItem(data: metrics[2])),
                    Container(width: 1, height: 40, color: tokens.dividerColor),
                    Expanded(child: _MetricItem(data: metrics[3])),
                  ],
                ),
              ],
            );
          }

          return Row(
            children: [
              for (int i = 0; i < metrics.length; i++) ...[
                if (i > 0)
                  Container(
                    width: 1,
                    height: 40,
                    color: tokens.dividerColor,
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                  ),
                Expanded(child: _MetricItem(data: metrics[i])),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MetricData {
  const _MetricData({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;
}

class _MetricItem extends StatelessWidget {
  const _MetricItem({required this.data});

  final _MetricData data;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(data.icon, size: 20, color: data.accent),
        const SizedBox(height: 6),
        Text(
          data.value,
          style: TextStyle(
            color: tokens.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            fontFamily: 'HindSiliguri',
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            data.label,
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              fontFamily: 'HindSiliguri',
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
