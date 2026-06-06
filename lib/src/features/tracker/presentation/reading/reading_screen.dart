import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../../core/database/app_database.dart';
import 'providers/selected_reading_date_controller.dart';
import 'sheets/add_edit_reading_sheet.dart';
import 'sheets/presets/reading_preset_sheet.dart';
import '../../../home/presentation/models/app_section.dart';

import 'widgets/reading_dashboard.dart';
import 'widgets/reading_date_switcher.dart';
import 'widgets/reading_sanctuary_header.dart';

class ReadingScreen extends ConsumerWidget {
  const ReadingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedReadingDateProvider);
    final items = ref.watch(readingItemsProvider);
    final logs = ref.watch(readingLogsProvider(selectedDate));
    final categories = ref.watch(readingCategoriesProvider);
    final reminders = ref.watch(readingReminderRulesProvider);
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final readingItems = items.asData?.value ?? const <TrackerItem>[];
    final readingCategories =
        categories.asData?.value ?? const <TrackerCategory>[];

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(phase6ManualPushControllerProvider.notifier).forcePush();
        await ref.read(syncRunPullOnceProvider)();
        ref.invalidate(readingItemsProvider);
        ref.invalidate(readingLogsProvider);
        ref.invalidate(readingCategoriesProvider);
        ref.invalidate(readingReminderRulesProvider);
      },
      floatingActionButton: IamFloatingAddButton(
        section: AppSection.reading,
        tooltip: l10n.addNewReading,
        onPressed: () {
          showIamAddActionSheet(
            context: context,
            newLabel: l10n.addNewReading,
            presetLabel: l10n.addFromPresets,
            onNewTap: () => showAddReadingSheet(context),
            onPresetTap: () => showReadingPresetSheet(
              context: context,
              categories: readingCategories,
              existingItems: readingItems,
            ),
          );
        },
      ),
      floatingActionButtonLocation: const OffsetFabLocation(),
      children: [
        const ReadingSanctuaryHeader(),
        const SizedBox(height: AppSpacing.lg),
        ReadingDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        items.when(
          data: (readingItems) => logs.when(
            data: (readingLogs) => categories.when(
              data: (readingCategories) => ReadingDashboard(
                date: selectedDate,
                items: readingItems,
                logs: readingLogs,
                categories: readingCategories,
                reminders:
                    reminders.whenOrNull(data: (value) => value) ??
                    const <ReminderRule>[],
              ),
              error: (error, _) => PremiumErrorCard(message: error.toString()),
              loading: () =>
                  PremiumLoadingCard(accentColor: tokens.readingAccent),
            ),
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            loading: () =>
                PremiumLoadingCard(accentColor: tokens.readingAccent),
          ),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: tokens.readingAccent),
        ),
      ],
    );
  }
}
