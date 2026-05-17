import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reports_repository.dart';

class ReportOverallCard extends StatelessWidget {
  const ReportOverallCard({
    required this.summary,
    required this.dateText,
    super.key,
  });

  final ReportsSummary summary;
  final String dateText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final percent = (summary.daily.overallProgress * 100).round();

    return PremiumCard(
      accent: tokens.reportsAccent,
      glow: true,
      child: Stack(
        children: [
          PositionedDirectional(
            top: -24,
            end: -12,
            child: Icon(
              Icons.auto_graph_rounded,
              color: tokens.reportsAccent.withValues(alpha: 0.06),
              size: AppIconSizes.display,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PremiumRoundBadge(
                    icon: Icons.favorite_rounded,
                    color: tokens.reportsAccent,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      l10n.mercyProgress,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: textTheme.headlineSmall?.copyWith(
                      color: tokens.reportsAccent,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                dateText,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PremiumProgressBar(
                progress: summary.daily.overallProgress,
                color: tokens.reportsAccent,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.reportsMercyNote,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
