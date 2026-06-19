import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class DuaSummaryCard extends StatelessWidget {
  const DuaSummaryCard({
    required this.totalCount,
    required this.favoriteCount,
    required this.visibleCount,
    super.key,
  });

  final int totalCount;
  final int favoriteCount;
  final int visibleCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return PremiumCard(
      accent: tokens.dua,
      glow: true,
      child: Stack(
        children: [
          PositionedDirectional(
            top: -20,
            end: -10,
            child: Icon(
              Icons.volunteer_activism_rounded,
              size: AppIconSizes.hero,
              color: tokens.dua.withValues(alpha: 0.06),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PremiumRoundBadge(
                    icon: Icons.auto_stories_rounded,
                    color: tokens.dua,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      l10n.duaLibrary,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    AppTimeFormatter.localizeDigits(
                      '$visibleCount',
                      l10n.localeName,
                    ),
                    style: textTheme.headlineSmall?.copyWith(
                      color: tokens.dua,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  PremiumMetricChip(
                    icon: Icons.menu_book_rounded,
                    label: l10n.duasAvailable,
                    value: AppTimeFormatter.localizeDigits(
                      '$totalCount',
                      l10n.localeName,
                    ),
                    color: tokens.dua,
                  ),
                  PremiumMetricChip(
                    icon: Icons.favorite_rounded,
                    label: l10n.savedDuas,
                    value: AppTimeFormatter.localizeDigits(
                      '$favoriteCount',
                      l10n.localeName,
                    ),
                    color: tokens.dua,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
