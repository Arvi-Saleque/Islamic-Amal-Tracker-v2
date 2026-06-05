import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_daily_amal_category_controller.dart';
import 'sheets/add_daily_amal_sheet.dart';
import 'widgets/daily_amal_dashboard.dart';

import 'providers/selected_daily_amal_date_controller.dart';
import 'widgets/daily_amal_screen_header.dart';
import 'widgets/daily_amal_date_switcher.dart';

class DailyAmalScreen extends ConsumerWidget {
  const DailyAmalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(dailyAmalItemsProvider);
    final logs = ref.watch(dailyAmalLogsProvider);
    final categories = ref.watch(dailyAmalScreenCategoriesProvider);
    final reminders = ref.watch(dailyAmalReminderRulesProvider);
    final selectedDate = ref.watch(selectedDailyAmalDateProvider);

    final tokens = context.tokens;

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(appSyncServiceProvider).requestSync();
            ref.invalidate(dailyAmalItemsProvider);
            ref.invalidate(dailyAmalLogsProvider);
            ref.invalidate(dailyAmalScreenCategoriesProvider);
            ref.invalidate(dailyAmalReminderRulesProvider);
      },
      children: [
        const DailyAmalScreenHeader(),
        const SizedBox(height: AppSpacing.lg),
        DailyAmalDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        items.when(
          data: (dailyItems) {
            return logs.when(
              data: (dailyLogs) => categories.when(
                data: (dailyCategories) => DailyAmalDashboard(
                  selectedDate: selectedDate,
                  categories: dailyCategories,
                  items: dailyItems,
                  logs: dailyLogs,
                  reminders:
                      reminders.whenOrNull(data: (value) => value) ??
                      const <ReminderRule>[],
                  onAddPressed: () => _showAddDailyAmalSheet(context),
                ),
                error: (error, _) =>
                    PremiumErrorCard(message: error.toString()),
                loading: () => PremiumLoadingCard(accentColor: tokens.amal),
              ),
              error: (error, _) => PremiumErrorCard(message: error.toString()),
              loading: () => PremiumLoadingCard(accentColor: tokens.amal),
            );
          },
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: tokens.amal),
        ),
      ],
    );
  }

  Future<void> _showAddDailyAmalSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (context) => const AddDailyAmalSheet(),
    );
  }
}
