import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/database/app_database.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../reminders/presentation/reminder_sheet.dart';
import '../../routines/presentation/routines_screen.dart';
import '../data/tracker_repository.dart';

part 'providers/dhikr_providers.dart';
part 'widgets/dhikr_widgets.dart';
part 'sheets/dhikr_sheets.dart';

class DhikrScreen extends ConsumerWidget {
  const DhikrScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDhikrDateProvider);
    final items = ref.watch(dhikrItemsProvider);
    final logs = ref.watch(dhikrLogsProvider(selectedDate));
    final categories = ref.watch(dhikrCategoriesProvider);
    final reminders = ref.watch(dhikrReminderRulesProvider);

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      children: [
        PremiumScreenHeader(
          title: l10n.dhikr,
          subtitle: l10n.dhikrSubtitle,
          icon: Icons.motion_photos_on_rounded,
          accent: tokens.dhikrAccent,
          trailing: PremiumSquareIconButton(
            icon: Icons.add_rounded,
            tooltip: l10n.addDhikr,
            color: tokens.dhikrAccent,
            onPressed: () => _showAddDhikrSheet(context),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _DhikrDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        items.when(
          data: (dhikrItems) => logs.when(
            data: (dhikrLogs) => categories.when(
              data: (dhikrCategories) => _DhikrDashboard(
                date: selectedDate,
                items: dhikrItems,
                logs: dhikrLogs,
                categories: dhikrCategories,
                reminders:
                    reminders.whenOrNull(data: (value) => value) ??
                    const <ReminderRule>[],
                onAddPressed: () => _showAddDhikrSheet(context),
              ),
              error: (error, _) => PremiumErrorCard(message: error.toString()),
              loading: () => PremiumLoadingCard(accentColor: tokens.dhikr),
            ),
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            loading: () => PremiumLoadingCard(accentColor: tokens.dhikr),
          ),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: tokens.dhikr),
        ),
      ],
    );
  }

  Future<void> _showAddDhikrSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => const AddEditDhikrSheet(),
    );
  }
}
