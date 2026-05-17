import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../prayer/presentation/prayer_times_card.dart';
import 'providers/today_dashboard_providers.dart';
import 'widgets/today_dashboard_widgets.dart';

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
          AsyncError(:final error) => TodayStatusCard(
            icon: Icons.error_outline,
            color: tokens.dangerColor,
            title: l10n.localDatabaseError,
            value: error.toString(),
          ),
          _ => TodayStatusCard(
            icon: Icons.storage_outlined,
            color: tokens.dua,
            title: l10n.preparingOfflineData,
            value: l10n.creatingTodayOfflineData,
          ),
        },
        PrayerTimesCard(date: DateTime.now(), compact: true),
        const SizedBox(height: AppSpacing.md),
        TodayAsyncSummaryCard(
          value: prayerLogs,
          icon: Icons.mosque_outlined,
          color: tokens.prayer,
          title: l10n.todayPrayerLogs,
          labelBuilder: (logs) => l10n.fixedPrayersReady(logs.length),
        ),
        const SizedBox(height: AppSpacing.md),
        TodayAsyncSummaryCard(
          value: dailyAmalCategories,
          icon: Icons.checklist_outlined,
          color: tokens.amal,
          title: l10n.dailyAmalCategories,
          labelBuilder: (categories) =>
              l10n.defaultCategoriesReady(categories.length),
        ),
        const SizedBox(height: AppSpacing.md),
        TodayAsyncSummaryCard(
          value: dhikrCategories,
          icon: Icons.repeat_outlined,
          color: tokens.dhikr,
          title: l10n.dhikrCategories,
          labelBuilder: (categories) =>
              l10n.counterGroupsReady(categories.length),
        ),
        const SizedBox(height: AppSpacing.md),
        TodayAsyncSummaryCard(
          value: readingCategories,
          icon: Icons.menu_book_outlined,
          color: tokens.dua,
          title: l10n.readingCategories,
          labelBuilder: (categories) =>
              l10n.progressGroupsReady(categories.length),
        ),
        const SizedBox(height: AppSpacing.md),
        TodayAsyncSummaryCard(
          value: gunahCategories,
          icon: Icons.lock_outline,
          color: tokens.warning,
          title: l10n.privateReflectionCategories,
          labelBuilder: (categories) =>
              l10n.positiveTrackingGroupsReady(categories.length),
        ),
        const SizedBox(height: AppSpacing.xl),
        TodayPrayerPreview(prayerLogs: prayerLogs),
      ],
    );
  }
}
