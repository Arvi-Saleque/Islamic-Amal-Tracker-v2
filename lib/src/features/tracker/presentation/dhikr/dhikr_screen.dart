import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_dhikr_date_controller.dart';
import 'sheets/add_edit_dhikr_sheet.dart';
import 'widgets/dhikr_dashboard.dart';
import 'widgets/dhikr_date_switcher.dart';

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
        DhikrDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        items.when(
          data: (dhikrItems) => logs.when(
            data: (dhikrLogs) => categories.when(
              data: (dhikrCategories) => DhikrDashboard(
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
