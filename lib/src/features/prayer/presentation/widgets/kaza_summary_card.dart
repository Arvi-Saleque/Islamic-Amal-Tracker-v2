import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/kaza_repository.dart';
import 'kaza_helpers.dart';

class KazaSummaryCard extends StatelessWidget {
  const KazaSummaryCard({required this.data, super.key});

  final KazaDashboardData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final allClear = data.lifetime.remaining == 0;

    return kazaPanelCard(
      context,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PremiumRoundIconBadge(
                  icon: allClear
                      ? Icons.check_circle_outline_rounded
                      : Icons.history_rounded,
                  accent: allClear ? tokens.success : tokens.warning,
                  size: AppIconSizes.summary,
                  iconSize: 26,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        allClear ? l10n.kazaAllClear : l10n.kazaTotalPending,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: tokens.textSecondary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        allClear
                            ? l10n.kazaAllClearSubtitle
                            : AppTimeFormatter.localizeDigits(
                                l10n.kazaPendingPrayers(
                                  data.lifetime.remaining,
                                ),
                                l10n.localeName,
                              ),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: allClear
                                  ? tokens.success
                                  : tokens.textPrimary,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 380 ? 2 : 4;
                return Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _SummaryTile(
                      label: l10n.kazaSelectedDay,
                      stats: data.daily,
                      width: _tileWidth(constraints.maxWidth, columns),
                    ),
                    _SummaryTile(
                      label: l10n.thisWeek,
                      stats: data.weekly,
                      width: _tileWidth(constraints.maxWidth, columns),
                    ),
                    _SummaryTile(
                      label: l10n.thisMonth,
                      stats: data.monthly,
                      width: _tileWidth(constraints.maxWidth, columns),
                    ),
                    _SummaryTile(
                      label: l10n.kazaLifetime,
                      stats: data.lifetime,
                      width: _tileWidth(constraints.maxWidth, columns),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  double _tileWidth(double maxWidth, int columns) {
    final totalSpacing = AppSpacing.sm * (columns - 1);
    return (maxWidth - totalSpacing) / columns;
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.stats,
    required this.width,
  });

  final String label;
  final KazaPeriodStats stats;
  final double width;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: tokens.cardBackgroundSoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: tokens.borderColor.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppTimeFormatter.localizeDigits(
                '${stats.remaining}',
                l10n.localeName,
              ),
              style: textTheme.titleLarge?.copyWith(
                color: stats.remaining == 0 ? tokens.success : tokens.warning,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              l10n.kazaRemaining,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              AppTimeFormatter.localizeDigits(
                '${l10n.kazaDone}: ${stats.completed}',
                l10n.localeName,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
