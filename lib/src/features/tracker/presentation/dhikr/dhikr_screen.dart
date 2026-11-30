import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_dhikr_date_controller.dart';
import 'providers/selected_dhikr_item_controller.dart';
import 'providers/pending_dhikr_input_provider.dart';
import 'providers/dhikr_daily_progress_provider.dart';
import 'sheets/add_edit_dhikr_sheet.dart';
import 'sheets/presets/dhikr_preset_sheet.dart';
import '../../../home/presentation/models/app_section.dart';

import 'widgets/dhikr_dashboard.dart';
import 'widgets/dhikr_date_switcher.dart';
import 'widgets/dhikr_sanctuary_header.dart';
import '../dhikr_showcase.dart';
import '../../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../daily_amal/providers/amal_view_controller.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

class DhikrScreen extends ConsumerStatefulWidget {
  const DhikrScreen({super.key});

  @override
  ConsumerState<DhikrScreen> createState() => _DhikrScreenState();
}

class _DhikrScreenState extends ConsumerState<DhikrScreen> {
  Future<void> _handleDhikrShowcaseStart() async {
    final selectedDate = ref.read(selectedDhikrDateProvider);
    final progressAsync = ref.read(dhikrDailyProgressProvider(selectedDate));
    final categories = ref.read(dhikrCategoriesProvider);

    if (progressAsync.isLoading || !progressAsync.hasValue) return;
    if (categories.isLoading || !categories.hasValue) return;

    final hasItems = progressAsync.value!.items.isNotEmpty;

    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final tourController = ref.read(showcaseTourControllerProvider);
    final config = DhikrShowcase.config(context, hasItems: hasItems);

    // The tour points at the whole page, not the by-time view.
    void showAll() => ref
        .read(dhikrViewChoiceProvider.notifier)
        .pick(const AmalViewChoice.all());
    if (pendingReplay == ShowcaseTourId.dhikr) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      showAll();
      await tourController.startTour(context, config, force: true);
    } else {
      final shouldStart = await tourController.shouldAutoStart(
        ShowcaseTourId.dhikr,
      );
      if (!mounted) return;
      if (shouldStart) showAll();
      await tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedDhikrDateProvider);

    ref.listen(dhikrDailyProgressProvider(selectedDate), (_, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleDhikrShowcaseStart();
        });
      }
    });

    ref.listen(dhikrCategoriesProvider, (_, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleDhikrShowcaseStart();
        });
      }
    });

    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.dhikr) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleDhikrShowcaseStart();
        });
      }
    });

    final pendingInput = ref.watch(pendingDhikrInputProvider);
    if (pendingInput != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(pendingDhikrInputProvider) == pendingInput) {
          ref.read(selectedDhikrItemIdProvider.notifier).select(pendingInput);
          ref.read(pendingDhikrInputProvider.notifier).set(null);
        }
      });
    }

    final categories = ref.watch(dhikrCategoriesProvider);
    final reminders = ref.watch(dhikrReminderRulesProvider);
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final progressAsync = ref.watch(dhikrDailyProgressProvider(selectedDate));
    final dhikrItems =
        progressAsync.asData?.value.items ?? const <TrackerItem>[];

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(phase6ManualPushControllerProvider.notifier).forcePush();
        await ref.read(syncRunPullOnceProvider)();
        ref.invalidate(dhikrDailyProgressProvider(selectedDate));
        ref.invalidate(dhikrCategoriesProvider);
        ref.invalidate(dhikrReminderRulesProvider);
      },
      floatingActionButton: DhikrShowcase.buildFabTarget(
        context,
        hasItems: dhikrItems.isNotEmpty,
        child: IamFloatingAddButton(
          section: AppSection.dhikr,
          tooltip: l10n.addNewDhikr,
          onPressed: () {
            showIamAddActionSheet(
              context: context,
              title: l10n.addDhikrTitle,
              titleSubtitle: l10n.addDhikrSubtitle,
              newLabel: l10n.createCustomDhikr,
              newSubtitle: l10n.createCustomDhikrDesc,
              presetLabel: l10n.addFromPresets,
              presetSubtitle: l10n.addFromPresetsDescDhikr,
              onNewTap: () => _showAddDhikrSheet(context),
              onPresetTap: () => showDhikrPresetSheet(context: context),
            );
          },
        ),
      ),
      floatingActionButtonLocation: const OffsetFabLocation(),
      children: [
        const DhikrSanctuaryHeader(),
        const SizedBox(height: AppSpacing.lg),
        DhikrDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        progressAsync.when(
          data: (progress) => categories.when(
            data: (dhikrCategories) => DhikrDashboard(
              date: selectedDate,
              progress: progress,
              categories: dhikrCategories,
              reminders:
                  reminders.whenOrNull(data: (value) => value) ??
                  const <ReminderRule>[],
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
    return showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (context) => const AddEditDhikrSheet(),
    );
  }
}
