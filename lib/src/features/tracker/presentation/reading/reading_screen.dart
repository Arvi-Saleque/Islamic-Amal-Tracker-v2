import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../../core/database/app_database.dart';
import 'providers/selected_reading_date_controller.dart';
import 'sheets/add_edit_reading_sheet.dart';
import 'sheets/presets/reading_preset_sheet.dart';
import '../../../home/presentation/models/app_section.dart';

import 'widgets/reading_dashboard.dart';
import 'widgets/reading_date_switcher.dart';
import 'widgets/reading_sanctuary_header.dart';
import '../reading_showcase.dart';
import '../../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../daily_amal/providers/amal_view_controller.dart';

class ReadingScreen extends ConsumerStatefulWidget {
  const ReadingScreen({super.key});

  @override
  ConsumerState<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends ConsumerState<ReadingScreen> {
  Future<void> _handleReadingShowcaseStart() async {
    final selectedDate = ref.read(selectedReadingDateProvider);
    final items = ref.read(readingItemsProvider);
    final logs = ref.read(readingLogsProvider(selectedDate));
    final categories = ref.read(readingCategoriesProvider);

    if (items.isLoading || !items.hasValue) return;
    if (logs.isLoading || !logs.hasValue) return;
    if (categories.isLoading || !categories.hasValue) return;

    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final tourController = ref.read(showcaseTourControllerProvider);
    final config = ReadingShowcase.config(
      context,
      hasItems: items.value?.isNotEmpty ?? false,
    );

    // The tour points at the whole page, not the by-time view.
    void showAll() => ref
        .read(readingViewChoiceProvider.notifier)
        .pick(const AmalViewChoice.all());
    if (pendingReplay == ShowcaseTourId.reading) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      showAll();
      await tourController.startTour(context, config, force: true);
    } else {
      final shouldStart = await tourController.shouldAutoStart(
        ShowcaseTourId.reading,
      );
      if (!mounted) return;
      if (shouldStart) showAll();
      await tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedReadingDateProvider);

    ref.listen(readingItemsProvider, (_, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleReadingShowcaseStart();
        });
      }
    });

    ref.listen(readingLogsProvider(selectedDate), (_, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleReadingShowcaseStart();
        });
      }
    });

    ref.listen(readingCategoriesProvider, (_, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleReadingShowcaseStart();
        });
      }
    });

    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.reading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleReadingShowcaseStart();
        });
      }
    });

    final items = ref.watch(readingItemsProvider);
    final logs = ref.watch(readingLogsProvider(selectedDate));
    final categories = ref.watch(readingCategoriesProvider);
    final reminders = ref.watch(readingReminderRulesProvider);
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final readingItems = items.asData?.value ?? const <TrackerItem>[];
    final readingCategories =
        categories.asData?.value ?? const <TrackerCategory>[];

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(phase6ManualPushControllerProvider.notifier).forcePush();
        await ref.read(syncRunPullOnceProvider)();
        ref.invalidate(readingItemsProvider);
        ref.invalidate(readingLogsProvider);
        ref.invalidate(readingCategoriesProvider);
        ref.invalidate(readingReminderRulesProvider);
      },
      floatingActionButton: ReadingShowcase.buildFabTarget(
        context,
        child: IamFloatingAddButton(
          section: AppSection.reading,
          tooltip: l10n.addNewReading,
          onPressed: () {
            showIamAddActionSheet(
              context: context,
              title: l10n.addReadingTitle,
              titleSubtitle: l10n.addReadingSubtitle,
              newLabel: l10n.createCustomReading,
              newSubtitle: l10n.createCustomReadingDesc,
              presetLabel: l10n.addFromPresets,
              presetSubtitle: l10n.addFromPresetsDescReading,
              onNewTap: () => showAddReadingSheet(context),
              onPresetTap: () => showReadingPresetSheet(
                context: context,
                categories: readingCategories,
                existingItems: readingItems,
              ),
            );
          },
        ),
      ),
      floatingActionButtonLocation: const OffsetFabLocation(),
      children: [
        const ReadingSanctuaryHeader(),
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
