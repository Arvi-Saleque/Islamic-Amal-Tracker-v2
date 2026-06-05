import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_reflection_date_controller.dart';
import 'sheets/add_edit_reflection_sheet.dart';
import 'sheets/manage_reflection_categories_sheet.dart';
import 'widgets/reflection_dashboard.dart';
import 'widgets/reflection_date_switcher.dart';

export 'models/reflection_item_action.dart';
export 'providers/selected_reflection_date_controller.dart';
export 'sheets/add_edit_reflection_sheet.dart';
export 'sheets/log_reflection_sheet.dart';
export 'widgets/reflection_dashboard.dart';
export 'widgets/reflection_date_switcher.dart';
export 'widgets/reflection_item_card.dart';
export 'widgets/reflection_item_menu.dart';
export 'widgets/reflection_list_title.dart';
export 'widgets/status_pill.dart';

class ReflectionScreen extends ConsumerWidget {
  const ReflectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedReflectionDateProvider);
    final items = ref.watch(reflectionItemsProvider);
    final logs = ref.watch(reflectionLogsProvider(selectedDate));
    final categories = ref.watch(reflectionCategoriesProvider);
    final reminders = ref.watch(reflectionReminderRulesProvider);

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(appSyncServiceProvider).requestSync();
            ref.invalidate(reflectionItemsProvider);
            ref.invalidate(reflectionLogsProvider);
            ref.invalidate(reflectionCategoriesProvider);
            ref.invalidate(reflectionReminderRulesProvider);
      },
      children: [
        PremiumScreenHeader(
          title: l10n.reflection,
          subtitle: l10n.reflectionSubtitle,
          icon: Icons.shield_outlined,
          accent: tokens.reflectionAccent,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PremiumSquareIconButton(
                icon: Icons.settings_rounded,
                tooltip: l10n.manageCategories,
                color: tokens.reflectionAccent,
                onPressed: () => showManageReflectionCategoriesSheet(context),
              ),
              const SizedBox(width: AppSpacing.sm),
              PremiumSquareIconButton(
                icon: Icons.add_rounded,
                tooltip: l10n.addReflection,
                color: tokens.reflectionAccent,
                onPressed: () => showAddReflectionSheet(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ReflectionDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        items.when(
          data: (reflectionItems) => logs.when(
            data: (reflectionLogs) => categories.when(
              data: (reflectionCategories) => ReflectionDashboard(
                date: selectedDate,
                items: reflectionItems,
                logs: reflectionLogs,
                categories: reflectionCategories,
                reminders:
                    reminders.whenOrNull(data: (value) => value) ??
                    const <ReminderRule>[],
                onAddPressed: () => showAddReflectionSheet(context),
              ),
              error: (error, _) => PremiumErrorCard(message: error.toString()),
              loading: () =>
                  PremiumLoadingCard(accentColor: tokens.reflectionAccent),
            ),
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            loading: () =>
                PremiumLoadingCard(accentColor: tokens.reflectionAccent),
          ),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () =>
              PremiumLoadingCard(accentColor: tokens.reflectionAccent),
        ),
      ],
    );
  }
}
