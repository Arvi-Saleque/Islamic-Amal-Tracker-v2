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

part 'providers/reflection_providers.dart';
part 'widgets/reflection_widgets.dart';
part 'sheets/reflection_sheets.dart';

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
      children: [
        PremiumScreenHeader(
          title: l10n.reflection,
          subtitle: l10n.reflectionSubtitle,
          icon: Icons.shield_outlined,
          accent: tokens.reflectionAccent,
          trailing: PremiumSquareIconButton(
            icon: Icons.add_rounded,
            tooltip: l10n.addReflection,
            color: tokens.reflectionAccent,
            onPressed: () => _showAddReflectionSheet(context),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ReflectionDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        items.when(
          data: (reflectionItems) => logs.when(
            data: (reflectionLogs) => categories.when(
              data: (reflectionCategories) => _ReflectionDashboard(
                date: selectedDate,
                items: reflectionItems,
                logs: reflectionLogs,
                categories: reflectionCategories,
                reminders:
                    reminders.whenOrNull(data: (value) => value) ??
                    const <ReminderRule>[],
                onAddPressed: () => _showAddReflectionSheet(context),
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
