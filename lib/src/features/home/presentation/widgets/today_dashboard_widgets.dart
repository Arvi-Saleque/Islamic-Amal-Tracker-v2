import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class TodayAsyncSummaryCard<T> extends StatelessWidget {
  const TodayAsyncSummaryCard({
    required this.value,
    required this.icon,
    required this.color,
    required this.title,
    required this.labelBuilder,
    super.key,
  });

  final AsyncValue<List<T>> value;
  final IconData icon;
  final Color color;
  final String title;
  final String Function(List<T> value) labelBuilder;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: (data) => TodayStatusCard(
        icon: icon,
        color: color,
        title: title,
        value: labelBuilder(data),
      ),
      error: (error, _) => TodayStatusCard(
        icon: Icons.error_outline,
        color: Theme.of(context).colorScheme.error,
        title: title,
        value: error.toString(),
      ),
      loading: () => TodayStatusCard(
        icon: icon,
        color: color,
        title: title,
        value: AppLocalizations.of(context).loadingFromLocalDatabase,
      ),
    );
  }
}

class TodayPrayerPreview extends StatelessWidget {
  const TodayPrayerPreview({required this.prayerLogs, super.key});

  final AsyncValue<List<PrayerLog>> prayerLogs;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return prayerLogs.maybeWhen(
      data: (logs) {
        if (logs.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.prayerSetup,
              style: textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final log in logs) ...[
              TodayStatusCard(
                icon: Icons.mosque_outlined,
                color: context.tokens.prayer,
                title: l10n.todayPrayerSetupTitle(
                  log.isJumuah
                      ? l10n.jumuah
                      : _prayerNameLabel(l10n, log.prayerName),
                  log.fardRakat,
                ),
                value: l10n.todayPrayerSetupDetails(
                  _fardStatusLabel(l10n, log.fardStatus),
                  log.sunnahBeforeRakat,
                  log.sunnahAfterRakat,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class TodayStatusCard extends StatelessWidget {
  const TodayStatusCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    super.key,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return PremiumCard(
      accent: color,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumRoundIconBadge(
            icon: icon,
            accent: color,
            size: AppIconSizes.xl,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  value,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: AppLineHeights.normal,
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

String _prayerNameLabel(AppLocalizations l10n, String name) {
  return switch (name) {
    'fajr' => l10n.fajr,
    'dhuhr' => l10n.dhuhr,
    'asr' => l10n.asr,
    'maghrib' => l10n.maghrib,
    'isha' => l10n.isha,
    _ => name,
  };
}

String _fardStatusLabel(AppLocalizations l10n, String status) {
  return switch (status) {
    'not_marked' => l10n.pending,
    'prayed' => l10n.prayed,
    'kaza' => l10n.kaza,
    'missed' => l10n.missed,
    'excused' => l10n.excused,
    _ => status,
  };
}
