import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../tracker/data/tracker_repository.dart';

final todayBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
  await ref
      .watch(prayerRepositoryProvider)
      .ensurePrayerLogsForDate(DateTime.now());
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
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            l10n.today,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.todaySubtitle,
            style: textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          switch (bootstrap) {
            AsyncData() => const SizedBox.shrink(),
            AsyncError(:final error) => _StatusCard(
              icon: Icons.error_outline,
              color: colorScheme.error,
              title: 'Local database error',
              value: error.toString(),
            ),
            _ => _StatusCard(
              icon: Icons.storage_outlined,
              color: tokens.dua,
              title: 'Preparing offline data',
              value: 'Creating today prayer logs and default categories',
            ),
          },
          _AsyncSummaryCard(
            value: prayerLogs,
            icon: Icons.mosque_outlined,
            color: tokens.prayer,
            title: 'Today prayer logs',
            labelBuilder: (logs) => '${logs.length} fixed prayers ready',
          ),
          const SizedBox(height: AppSpacing.md),
          _AsyncSummaryCard(
            value: dailyAmalCategories,
            icon: Icons.checklist_outlined,
            color: tokens.amal,
            title: 'Daily Amal categories',
            labelBuilder: (categories) =>
                '${categories.length} default categories',
          ),
          const SizedBox(height: AppSpacing.md),
          _AsyncSummaryCard(
            value: dhikrCategories,
            icon: Icons.repeat_outlined,
            color: tokens.dhikr,
            title: 'Dhikr categories',
            labelBuilder: (categories) => '${categories.length} counter groups',
          ),
          const SizedBox(height: AppSpacing.md),
          _AsyncSummaryCard(
            value: readingCategories,
            icon: Icons.menu_book_outlined,
            color: tokens.dua,
            title: 'Reading categories',
            labelBuilder: (categories) =>
                '${categories.length} progress groups',
          ),
          const SizedBox(height: AppSpacing.md),
          _AsyncSummaryCard(
            value: gunahCategories,
            icon: Icons.lock_outline,
            color: tokens.warning,
            title: 'Private reflection categories',
            labelBuilder: (categories) =>
                '${categories.length} positive tracking groups',
          ),
          const SizedBox(height: AppSpacing.xl),
          _PrayerPreview(prayerLogs: prayerLogs),
        ],
      ),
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
        value: 'Loading from local database',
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

    return prayerLogs.maybeWhen(
      data: (logs) {
        if (logs.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Prayer setup',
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
                title: '${log.prayerName} - ${log.fardRakat} fard rakat',
                value:
                    'Fard: ${log.fardStatus} | Sunnah before: ${log.sunnahBeforeRakat} | Sunnah after: ${log.sunnahAfterRakat}',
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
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
                      height: 1.35,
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
