import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';

class ReminderSummaryCard extends StatelessWidget {
  const ReminderSummaryCard({
    required this.todayCount,
    required this.upcomingCount,
    required this.doneCount,
    required this.tokens,
    required this.isDark,
    super.key,
  });

  final int todayCount;
  final int upcomingCount;
  final int doneCount;
  final AppThemeTokens tokens;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.08 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ]),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStat(
            l10n.reminderTabToday,
            AppTimeFormatter.localizeDigits(
              todayCount.toString(),
              l10n.localeName,
            ),
            Icons.calendar_today_rounded,
            tokens.primaryAccent,
          ),
          _buildDivider(),
          _buildStat(
            l10n.reminderUpcomingSectionTitle,
            AppTimeFormatter.localizeDigits(
              upcomingCount.toString(),
              l10n.localeName,
            ),
            Icons.schedule_rounded,
            tokens.primaryAccent,
          ),
          _buildDivider(),
          _buildStat(
            l10n.done,
            AppTimeFormatter.localizeDigits(
              doneCount.toString(),
              l10n.localeName,
            ),
            Icons.check_circle_rounded,
            tokens.primaryAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 28,
      width: 1,
      color: tokens.borderColor.withValues(alpha: 0.1),
    );
  }

  Widget _buildStat(String label, String countStr, IconData icon, Color color) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(
                countStr,
                style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
