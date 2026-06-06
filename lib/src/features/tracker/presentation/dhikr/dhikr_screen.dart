import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_dhikr_date_controller.dart';
import 'sheets/add_edit_dhikr_sheet.dart';
import 'sheets/presets/dhikr_preset_sheet.dart';
import '../../../home/presentation/models/app_section.dart';

import 'widgets/dhikr_dashboard.dart';
import 'widgets/dhikr_date_switcher.dart';
import 'widgets/dhikr_sanctuary_header.dart';

class DhikrScreen extends ConsumerWidget {
  const DhikrScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDhikrDateProvider);
    final items = ref.watch(dhikrItemsProvider);
    final logs = ref.watch(dhikrLogsProvider(selectedDate));
    final categories = ref.watch(dhikrCategoriesProvider);
    final reminders = ref.watch(dhikrReminderRulesProvider);
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final dhikrItems = items.asData?.value ?? const <TrackerItem>[];
    final dhikrCategories =
        categories.asData?.value ?? const <TrackerCategory>[];

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(phase6ManualPushControllerProvider.notifier).forcePush();
        await ref.read(syncRunPullOnceProvider)();
        ref.invalidate(dhikrItemsProvider);
        ref.invalidate(dhikrLogsProvider);
        ref.invalidate(dhikrCategoriesProvider);
        ref.invalidate(dhikrReminderRulesProvider);
      },
      floatingActionButton: IamFloatingAddButton(
        section: AppSection.dhikr,
        tooltip: l10n.addNewDhikr,
        onPressed: () {
          showIamAddActionSheet(
            context: context,
            newLabel: l10n.addNewDhikr,
            presetLabel: l10n.addFromPresets,
            onNewTap: () => _showAddDhikrSheet(context),
            onPresetTap: () => showDhikrPresetSheet(
              context: context,
              categories: dhikrCategories,
              existingItems: dhikrItems,
            ),
          );
        },
      ),
      floatingActionButtonLocation: const OffsetFabLocation(),
      children: [
        const DhikrSanctuaryHeader(),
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
              ),
              error: (error, _) => PremiumErrorCard(message: error.toString()),
              loading: () =>
                  PremiumLoadingCard(accentColor: tokens.dhikrAccent),
            ),
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            loading: () => PremiumLoadingCard(accentColor: tokens.dhikrAccent),
          ),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: tokens.dhikrAccent),
        ),
      ],
    );
  }

  Future<void> _showAddDhikrSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (context) => const AddEditDhikrSheet(),
    );
  }
}
