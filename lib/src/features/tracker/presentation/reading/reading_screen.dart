import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_reading_date_controller.dart';
import 'sheets/add_edit_reading_sheet.dart';
import 'widgets/reading_dashboard.dart';
import 'widgets/reading_date_switcher.dart';

class ReadingScreen extends ConsumerWidget {
  const ReadingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedReadingDateProvider);
    final items = ref.watch(readingItemsProvider);
    final logs = ref.watch(readingLogsProvider(selectedDate));
    final categories = ref.watch(readingCategoriesProvider);
    final reminders = ref.watch(readingReminderRulesProvider);

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      children: [
        PremiumScreenHeader(
          title: l10n.reading,
          subtitle: l10n.readingSubtitle,
          icon: Icons.menu_book_rounded,
          accent: tokens.readingAccent,
          trailing: PremiumSquareIconButton(
            icon: Icons.add_rounded,
            tooltip: l10n.addReading,
            color: tokens.readingAccent,
            onPressed: () => showAddReadingSheet(context),
          ),
        ),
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
                onAddPressed: () => showAddReadingSheet(context),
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
