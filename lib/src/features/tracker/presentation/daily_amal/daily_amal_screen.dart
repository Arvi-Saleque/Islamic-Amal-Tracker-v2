import '../../../../../core/sync/application/phase6_manual_push_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../data/tracker_repository.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_daily_amal_category_controller.dart';
import 'providers/amal_daily_progress_provider.dart';
import 'providers/amal_view_controller.dart';
import 'sheets/add_item/add_daily_amal_sheet.dart';
import 'sheets/presets/daily_amal_preset_sheet.dart';
import 'widgets/dashboard/daily_amal_dashboard.dart';
import '../amal_showcase.dart';

import '../../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../home/presentation/models/app_section.dart';

import 'providers/selected_daily_amal_date_controller.dart';
import 'widgets/daily_amal_screen_header.dart';
import 'widgets/daily_amal_date_switcher.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

class DailyAmalScreen extends ConsumerStatefulWidget {
  const DailyAmalScreen({super.key});

  @override
  ConsumerState<DailyAmalScreen> createState() => _DailyAmalScreenState();
}

class _DailyAmalScreenState extends ConsumerState<DailyAmalScreen> {
  Future<void> _handleAmalShowcaseStart() async {
    final selectedDate = ref.read(selectedDailyAmalDateProvider);
    final progressAsync = ref.read(amalDailyProgressProvider(selectedDate));
    final categories = ref.read(dailyAmalScreenCategoriesProvider);

    if (progressAsync.isLoading || !progressAsync.hasValue) return;
    if (categories.isLoading || !categories.hasValue) return;

    final items = progressAsync.value!.items;

    final categoriesWithItems = categories.value!.where((category) {
      return items.any((item) => item.categoryId == category.id);
    }).toList();

    final hasCategories = categoriesWithItems.isNotEmpty;

    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final tourController = ref.read(showcaseTourControllerProvider);
    final config = AmalShowcase.config(context, hasCategories: hasCategories);

    if (pendingReplay == ShowcaseTourId.amal) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      ref.read(selectedDailyAmalCategoryProvider.notifier).select(null);
      ref
          .read(amalViewChoiceProvider.notifier)
          .pick(const AmalViewChoice.all());
      await tourController.startTour(context, config, force: true);
    } else {
      final shouldStart = await tourController.shouldAutoStart(
        ShowcaseTourId.amal,
      );
      if (!mounted) return;
      if (shouldStart) {
        ref.read(selectedDailyAmalCategoryProvider.notifier).select(null);
        ref
            .read(amalViewChoiceProvider.notifier)
            .pick(const AmalViewChoice.all());
      }
      await tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      amalDailyProgressProvider(ref.watch(selectedDailyAmalDateProvider)),
      (_, next) {
        if (next.hasValue && !next.isLoading) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _handleAmalShowcaseStart();
          });
        }
      },
    );

    ref.listen(dailyAmalScreenCategoriesProvider, (_, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleAmalShowcaseStart();
        });
      }
    });

    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.amal) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleAmalShowcaseStart();
        });
      }
    });

    final categories = ref.watch(dailyAmalScreenCategoriesProvider);
    final reminders = ref.watch(dailyAmalReminderRulesProvider);
    final selectedDate = ref.watch(selectedDailyAmalDateProvider);
    final progressAsync = ref.watch(amalDailyProgressProvider(selectedDate));

    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final dailyItems =
        progressAsync.asData?.value.items ?? const <TrackerItem>[];
    final dailyCategories =
        categories.asData?.value ?? const <TrackerCategory>[];

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(phase6ManualPushControllerProvider.notifier).forcePush();
        await ref.read(syncRunPullOnceProvider)();
        ref.invalidate(amalDailyProgressProvider(selectedDate));
        ref.invalidate(dailyAmalScreenCategoriesProvider);
        ref.invalidate(dailyAmalReminderRulesProvider);
      },
      floatingActionButton: AmalShowcase.buildFabTarget(
        context,
        hasCategories: dailyCategories
            .where((c) => dailyItems.any((i) => i.categoryId == c.id))
            .isNotEmpty,
        child: IamFloatingAddButton(
          section: AppSection.amal,
          tooltip: l10n.addNewAmal,
          onPressed: () {
            showIamAddActionSheet(
              context: context,
              title: l10n.addAmalTitle,
              titleSubtitle: l10n.addAmalSubtitle,
              newLabel: l10n.createCustomAmal,
              newSubtitle: l10n.createCustomAmalDesc,
              presetLabel: l10n.addFromPresets,
              presetSubtitle: l10n.addFromPresetsDescAmal,
              onNewTap: () => _showAddDailyAmalSheet(context),
              onPresetTap: () async {
                // "Already added" must mean added at all, not on the day
                // picked on this screen.
                final activeItems = await ref
                    .read(trackerRepositoryProvider)
                    .getItems(TrackerSection.dailyAmal);
                if (!context.mounted) return;
                await showDailyAmalPresetSheet(
                  context: context,
                  categories: dailyCategories,
                  existingItems: activeItems,
                );
              },
            );
          },
        ),
      ),
      floatingActionButtonLocation: const OffsetFabLocation(),
      children: [
        const DailyAmalScreenHeader(),
        const SizedBox(height: AppSpacing.lg),
        DailyAmalDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        progressAsync.when(
          data: (progress) => categories.when(
            data: (dailyCategories) => DailyAmalDashboard(
              selectedDate: selectedDate,
              categories: dailyCategories,
              progress: progress,
              reminders:
                  reminders.whenOrNull(data: (value) => value) ??
                  const <ReminderRule>[],
            ),
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            loading: () => PremiumLoadingCard(accentColor: tokens.amal),
          ),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: tokens.amal),
        ),
      ],
    );
  }

  Future<void> _showAddDailyAmalSheet(BuildContext context) {
    return showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (context) => const AddDailyAmalSheet(),
    );
  }
}
