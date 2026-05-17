import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/presentation/prayer_times_card.dart';
import '../../tracker/data/tracker_repository.dart';

final todayBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
  final jumuahTrackingEnabled = await ref.watch(
    jumuahTrackingEnabledProvider.future,
  );
  await ref
      .watch(prayerRepositoryProvider)
      .ensurePrayerLogsForDate(
        DateTime.now(),
        jumuahTrackingEnabled: jumuahTrackingEnabled,
      );
});

final todayPrayerLogsProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(prayerRepositoryProvider)
      .watchPrayerLogsForDate(DateTime.now());
});

final dailyAmalCategoriesProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.dailyAmal);
});

final dhikrCategoriesProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.dhikr);
});

final readingCategoriesProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.reading);
});

final gunahCategoriesProvider = StreamProvider((ref) {
  ref.watch(todayBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.gunah);
});

class TodayDashboard extends ConsumerWidget {
  const TodayDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bootstrap = ref.watch(todayBootstrapProvider);
    final prayerLogs = ref.watch(todayPrayerLogsProvider);
    final dailyAmalCategories = ref.watch(dailyAmalCategoriesProvider);
    final dhikrCategories = ref.watch(dhikrCategoriesProvider);
    final readingCategories = ref.watch(readingCategoriesProvider);
    final gunahCategories = ref.watch(gunahCategoriesProvider);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: l10n.today,
        subtitle: l10n.todaySubtitle,
        icon: Icons.today_rounded,
        accent: tokens.primaryAccent,
      ),
      children: [
        switch (bootstrap) {
          AsyncData() => const SizedBox.shrink(),
          AsyncError(:final error) => _StatusCard(
            icon: Icons.error_outline,
            color: tokens.dangerColor,
            title: l10n.localDatabaseError,
            value: error.toString(),
          ),
          _ => _StatusCard(
            icon: Icons.storage_outlined,
            color: tokens.dua,
            title: l10n.preparingOfflineData,
            value: l10n.creatingTodayOfflineData,
          ),
        },
        PrayerTimesCard(date: DateTime.now(), compact: true),
        const SizedBox(height: AppSpacing.md),
        _AsyncSummaryCard(
          value: prayerLogs,
          icon: Icons.mosque_outlined,
          color: tokens.prayer,
          title: l10n.todayPrayerLogs,
          labelBuilder: (logs) => l10n.fixedPrayersReady(logs.length),
        ),
        const SizedBox(height: AppSpacing.md),
        _AsyncSummaryCard(
          value: dailyAmalCategories,
          icon: Icons.checklist_outlined,
          color: tokens.amal,
          title: l10n.dailyAmalCategories,
          labelBuilder: (categories) =>
              l10n.defaultCategoriesReady(categories.length),
        ),
        const SizedBox(height: AppSpacing.md),
        _AsyncSummaryCard(
          value: dhikrCategories,
          icon: Icons.repeat_outlined,
          color: tokens.dhikr,
          title: l10n.dhikrCategories,
          labelBuilder: (categories) =>
              l10n.counterGroupsReady(categories.length),
        ),
        const SizedBox(height: AppSpacing.md),
        _AsyncSummaryCard(
          value: readingCategories,
          icon: Icons.menu_book_outlined,
          color: tokens.dua,
          title: l10n.readingCategories,
          labelBuilder: (categories) =>
              l10n.progressGroupsReady(categories.length),
        ),
        const SizedBox(height: AppSpacing.md),
        _AsyncSummaryCard(
          value: gunahCategories,
          icon: Icons.lock_outline,
          color: tokens.warning,
          title: l10n.privateReflectionCategories,
          labelBuilder: (categories) =>
              l10n.positiveTrackingGroupsReady(categories.length),
        ),
        const SizedBox(height: AppSpacing.xl),
        _PrayerPreview(prayerLogs: prayerLogs),
      ],
    );
  }
}

class _AsyncSummaryCard<T> extends StatelessWidget {
  const _AsyncSummaryCard({
    required this.value,
    required this.icon,
    required this.color,
    required this.title,
    required this.labelBuilder,
  });

  final AsyncValue<List<T>> value;
  final IconData icon;
  final Color color;
  final String title;
  final String Function(List<T> value) labelBuilder;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: (data) => _StatusCard(
        icon: icon,
        color: color,
        title: title,
        value: labelBuilder(data),
      ),
      error: (error, _) => _StatusCard(
        icon: Icons.error_outline,
        color: Theme.of(context).colorScheme.error,
        title: title,
        value: error.toString(),
      ),
      loading: () => _StatusCard(
        icon: icon,
        color: color,
        title: title,
        value: AppLocalizations.of(context).loadingFromLocalDatabase,
      ),
    );
  }
}

class _PrayerPreview extends StatelessWidget {
  const _PrayerPreview({required this.prayerLogs});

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
              _StatusCard(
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

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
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
