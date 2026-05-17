import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../reminders/presentation/reminder_sheet.dart';
import '../../routines/presentation/routines_screen.dart';
import '../data/tracker_repository.dart';

part 'providers/daily_amal_providers.dart';
part 'widgets/daily_amal_widgets.dart';
part 'sheets/daily_amal_sheets.dart';

class DailyAmalScreen extends ConsumerWidget {
  const DailyAmalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(dailyAmalItemsProvider);
    final logs = ref.watch(dailyAmalLogsProvider);
    final categories = ref.watch(dailyAmalScreenCategoriesProvider);
    final reminders = ref.watch(dailyAmalReminderRulesProvider);

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final canPop = Navigator.of(context).canPop();

    return PremiumPageScaffold(
      children: [
        PremiumScreenHeader(
          title: l10n.amal,
          subtitle: l10n.amalSubtitle,
          icon: Icons.checklist_rounded,
          accent: tokens.amalAccent,
          leading: canPop
              ? PremiumSquareIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => Navigator.of(context).maybePop(),
                )
              : null,
          trailing: PremiumSquareIconButton(
            icon: Icons.tune_rounded,
            tooltip: l10n.manageCategories,
            onPressed: () => _showHeaderMenu(context, ref),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        items.when(
          data: (dailyItems) {
            return logs.when(
              data: (dailyLogs) => categories.when(
                data: (dailyCategories) => _DailyAmalDashboard(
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
      builder: (context) => const AddDailyAmalSheet(),
    );
  }

  Future<void> _showHeaderMenu(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final categories =
        ref
            .read(dailyAmalScreenCategoriesProvider)
            .whenOrNull(data: (value) => value) ??
        const <TrackerCategory>[];
    final items =
        ref.read(dailyAmalItemsProvider).whenOrNull(data: (value) => value) ??
        const <TrackerItem>[];

    final selection = await showModalBottomSheet<_DailyAmalHeaderAction>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.auto_awesome_rounded),
              title: Text(l10n.addFromPresets),
              onTap: () =>
                  Navigator.of(context).pop(_DailyAmalHeaderAction.presets),
            ),
            ListTile(
              leading: const Icon(Icons.tune_rounded),
              title: Text(l10n.manageCategories),
              onTap: () => Navigator.of(
                context,
              ).pop(_DailyAmalHeaderAction.manageCategories),
            ),
          ],
        ),
      ),
    );

    if (selection == null || !context.mounted) return;

    switch (selection) {
      case _DailyAmalHeaderAction.presets:
        await _showPresetSheet(
          context: context,
          categories: categories,
          existingItems: items,
        );
      case _DailyAmalHeaderAction.manageCategories:
        await _showManageCategoriesSheet(context);
    }
  }
}
