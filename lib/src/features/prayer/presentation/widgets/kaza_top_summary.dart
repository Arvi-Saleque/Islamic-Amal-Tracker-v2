import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/kaza_repository.dart';
import '../screens/kaza_monthly_summary_screen.dart';

class KazaTopSummary extends ConsumerWidget {
  const KazaTopSummary({
    required this.data,
    required this.selectedDate,
    super.key,
  });

  final KazaDashboardData data;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final doneThisMonth = data.monthly.completed;
    final thisMonthPending = data.lifetime.remaining; // Recent Missed

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) =>
                  KazaMonthlySummaryScreen(initialDate: selectedDate),
            ),
          );
        },
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: tokens.borderColor),
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tokens.prayerAccent.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.history_rounded,
                            color: tokens.prayerAccent,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.kazaRecentMissed,
                                style: textTheme.labelSmall?.copyWith(
                                  color: tokens.textSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                AppTimeFormatter.localizeDigits(
                                  thisMonthPending.toString(),
                                  l10n.localeName,
                                ),
                                style: textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textPrimary,
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                l10n.kazaPrayersCount,
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 60, color: tokens.borderColor),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _StatColumn(
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: tokens.success,
                      label: l10n.kazaDoneThisMonth,
                      count: doneThisMonth,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    Icons.chevron_right,
                    color: tokens.textSecondary,
                    size: 24,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.count,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: iconColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          AppTimeFormatter.localizeDigits(count.toString(), l10n.localeName),
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: tokens.textPrimary,
            height: 1.1,
          ),
        ),
        Text(
          l10n.kazaPrayersCount,
          style: textTheme.bodySmall?.copyWith(
            color: tokens.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
