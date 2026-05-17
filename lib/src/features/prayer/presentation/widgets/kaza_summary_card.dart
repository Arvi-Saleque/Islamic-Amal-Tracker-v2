import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'kaza_helpers.dart';

class KazaSummaryCard extends StatelessWidget {
  const KazaSummaryCard({required this.totalPending, super.key});

  final int totalPending;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final allClear = totalPending == 0;

    return kazaPanelCard(
      context,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            PremiumRoundIconBadge(
              icon: allClear
                  ? Icons.check_circle_outline_rounded
                  : Icons.hourglass_bottom_rounded,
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
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    allClear
                        ? l10n.kazaAllClearSubtitle
                        : l10n.kazaPendingPrayers(totalPending),
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: allClear ? tokens.success : colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
