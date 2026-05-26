import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/kaza_repository.dart';
import 'kaza_date_switcher.dart';
import 'kaza_encouragement_card.dart';
import 'kaza_helpers.dart';
import 'kaza_prayer_row.dart';
import 'kaza_summary_card.dart';

class KazaBody extends ConsumerWidget {
  const KazaBody({required this.data, required this.selectedDate, super.key});

  final KazaDashboardData data;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(minuteTickerProvider);
    final isToday = AppDateUtils.isSameDate(selectedDate, now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PremiumScreenHeader(
          title: l10n.kazaManager,
          subtitle: l10n.kazaManagerSubtitle,
          icon: Icons.history_edu_rounded,
          accent: context.tokens.prayerAccent,
          leading: PremiumSquareIconButton(
            icon: Icons.arrow_back_ios_new_rounded,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).pop(),
            color: context.tokens.prayerAccent,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        KazaSummaryCard(data: data),
        const SizedBox(height: AppSpacing.lg),
        KazaDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        _KazaChecklistTitle(
          title: isToday ? l10n.kazaTodayMakeup : l10n.kazaDateMakeup,
        ),
        const SizedBox(height: AppSpacing.md),
        if (data.selectedDateLogs.isEmpty)
          const _NoKazaPrayersCard()
        else
          for (final log in data.selectedDateLogs)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: KazaPrayerRow(log: log),
            ),
        const SizedBox(height: AppSpacing.sm),
        const KazaEncouragementCard(),
      ],
    );
  }
}

class _NoKazaPrayersCard extends StatelessWidget {
  const _NoKazaPrayersCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return kazaPanelCard(
      context,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PremiumRoundIconBadge(
              icon: Icons.check_circle_outline_rounded,
              accent: tokens.success,
              size: AppIconSizes.badge,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.kazaNoPrayersTitle,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.kazaNoPrayersSubtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                      height: AppLineHeights.normal,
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

class _KazaChecklistTitle extends StatelessWidget {
  const _KazaChecklistTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
      children: [
        Icon(Icons.mosque_outlined, color: tokens.prayer, size: 18),
        const SizedBox(width: AppSpacing.sm),
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}
