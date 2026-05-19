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
        final metrics = [
          _MetricData(
            icon: Icons.notifications_active_rounded,
            label: l10n.activeReminders,
            value: activeCount.toString(),
            accent: tokens.settingsAccent,
          ),
          _MetricData(
            icon: Icons.today_rounded,
            label: l10n.scheduledToday,
            value: todayCount.toString(),
            accent: tokens.amal,
          ),
          _MetricData(
            icon: Icons.mosque_rounded,
            label: l10n.prayerLinked,
            value: prayerLinkedCount.toString(),
            accent: tokens.prayer,
          ),
          _MetricData(
            icon: Icons.label_rounded,
            label: l10n.custom,
            value: customCount.toString(),
            accent: tokens.primaryAccent,
          ),
        ];

        if (isSmall) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(child: _MetricCapsule(data: metrics[0])),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: _MetricCapsule(data: metrics[1])),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(child: _MetricCapsule(data: metrics[2])),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: _MetricCapsule(data: metrics[3])),
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            for (int i = 0; i < metrics.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(child: _MetricCapsule(data: metrics[i])),
            ],
          ],
        );
      },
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

class _MetricCapsule extends StatelessWidget {
  const _MetricCapsule({required this.data});

  final _MetricData data;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            data.accent.withValues(alpha: isDark ? 0.12 : 0.07),
            tokens.cardBackgroundSoft,
          ],
        ),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: data.accent.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: data.accent.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 3,
                color: data.accent.withValues(alpha: 0.55),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.md,
              horizontal: AppSpacing.sm,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        data.accent.withValues(alpha: 0.2),
                        data.accent.withValues(alpha: 0.06),
                      ],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: data.accent.withValues(alpha: 0.28),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: data.accent.withValues(alpha: 0.15),
                        blurRadius: 10,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: Icon(data.icon, size: 18, color: data.accent),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  data.value,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'HindSiliguri',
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
                      fontWeight: FontWeight.w600,
                      fontFamily: 'HindSiliguri',
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
