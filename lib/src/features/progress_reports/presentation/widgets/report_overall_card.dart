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
            top: -16,
            end: -16,
            child: Icon(
              Icons.auto_graph_rounded,
              color: tokens.reportsAccent.withValues(alpha: 0.08),
              size: AppIconSizes.display,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Category Tag
              Text(
                l10n.todaySnapshot.toUpperCase(),
                style: textTheme.labelMedium?.copyWith(
                  color: tokens.reportsAccent,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      dateText,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: textTheme.displaySmall?.copyWith(
                      color: tokens.reportsAccent,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumProgressBar(
                progress: summary.daily.overallProgress,
                color: tokens.reportsAccent,
                height: 8,
              ),
              const SizedBox(height: AppSpacing.lg),
              // Mercy Note
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colorScheme.onSurface.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: colorScheme.onSurface.withValues(alpha: 0.06),
                    width: 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: tokens.reportsAccent.withValues(alpha: 0.8),
                      size: AppIconSizes.sm,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.reportsMercyNote,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.45,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
