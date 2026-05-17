import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../reminders/presentation/reminder_sheet.dart';
import '../../routines/presentation/routines_screen.dart';
import '../data/tracker_repository.dart';

part 'providers/reading_providers.dart';
part 'widgets/reading_widgets.dart';
part 'sheets/reading_sheets.dart';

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
            onPressed: () => _showAddReadingSheet(context),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ReadingDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        items.when(
          data: (readingItems) => logs.when(
            data: (readingLogs) => categories.when(
              data: (readingCategories) => _ReadingDashboard(
                date: selectedDate,
                items: readingItems,
                logs: readingLogs,
                categories: readingCategories,
                reminders:
                    reminders.whenOrNull(data: (value) => value) ??
                    const <ReminderRule>[],
                onAddPressed: () => _showAddReadingSheet(context),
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
