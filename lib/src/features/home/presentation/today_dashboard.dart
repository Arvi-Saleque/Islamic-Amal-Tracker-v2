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
    final tokens = context.tokens;

    final bootstrap = ref.watch(todayBootstrapProvider);
    final prayerLogs = ref.watch(todayPrayerLogsProvider);
    final amalItems = ref.watch(todayAmalItemsProvider);
    final amalLogs = ref.watch(todayAmalLogsProvider);
    final dhikrItems = ref.watch(todayDhikrItemsProvider);
    final dhikrLogs = ref.watch(todayDhikrLogsProvider);
    final readingCategories = ref.watch(readingCategoriesProvider);
    final duaCategories = ref.watch(todayDuaCategoriesProvider);
    final gunahCategories = ref.watch(gunahCategoriesProvider);

    return PremiumPageScaffold(
      header: TodayGreetingHeader(
        prayerLogs: prayerLogs,
        amalItems: amalItems,
        amalLogs: amalLogs,
        dhikrItems: dhikrItems,
        dhikrLogs: dhikrLogs,
      ),
      children: [
        // Bootstrap status — only shown while seeding or on error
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

        // ── Prayer (top priority) ──────────────────────────────────────────
        TodaySectionLabel(
          label: l10n.prayer,
          accent: tokens.prayerAccent,
          icon: Icons.mosque_outlined,
        ),
        const SizedBox(height: AppSpacing.sm),
        TodayPrayerHeroCard(prayerLogs: prayerLogs),
        const SizedBox(height: AppSpacing.sm),
        PrayerTimesCard(date: DateTime.now(), compact: true),

        // ── Daily Amal (second priority) ──────────────────────────────────
        const SizedBox(height: AppSpacing.lg),
        TodaySectionLabel(
          label: l10n.amal,
          accent: tokens.amalAccent,
          icon: Icons.checklist_outlined,
        ),
        const SizedBox(height: AppSpacing.sm),
        TodayAmalSummaryCard(items: amalItems, logs: amalLogs),

        // ── Dhikr (third priority) ────────────────────────────────────────
        const SizedBox(height: AppSpacing.lg),
        TodaySectionLabel(
          label: l10n.dhikr,
          accent: tokens.dhikrAccent,
          icon: Icons.repeat_outlined,
        ),
        const SizedBox(height: AppSpacing.sm),
        TodayDhikrSummaryCard(items: dhikrItems, logs: dhikrLogs),

        // ── Secondary sections grid ───────────────────────────────────────
        const SizedBox(height: AppSpacing.lg),
        TodaySectionLabel(
          label: l10n.more,
          accent: tokens.textSecondary,
          icon: Icons.apps_outlined,
        ),
        const SizedBox(height: AppSpacing.sm),
        TodaySecondaryGrid(
          readingCategories: readingCategories,
          duaCategories: duaCategories,
          reflectionCategories: gunahCategories,
        ),

        // ── Motivational insight ──────────────────────────────────────────
        const SizedBox(height: AppSpacing.lg),
        const TodayInsightCard(),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
