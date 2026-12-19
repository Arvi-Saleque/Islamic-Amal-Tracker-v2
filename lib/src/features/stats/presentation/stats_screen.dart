import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/providers/rollover_aware_date_controller.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../leaderboard/presentation/stats_leaderboard_card.dart';
import '../../partner_sharing/data/partner_sharing_models.dart' as partner;
import '../../prayer/data/kaza_repository.dart';
import '../../prayer/data/prayer_gender_service.dart';
import '../../prayer/data/takbir_ula_providers.dart';
import '../../prayer/domain/prayer_gender.dart';
import '../../prayer/domain/takbir_ula_streak.dart';
import '../../prayer/presentation/kaza_screen.dart';
import '../../partner_sharing/data/partner_sharing_repository.dart';
import '../../tracker/presentation/reflection/utils/reflection_note_helper.dart';
import '../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../tracker/presentation/reading/utils/reading_l10n_helper.dart';
import '../data/prayer_stats_rules.dart';
import '../data/stats_models.dart';
import '../data/stats_repository_provider.dart';

import 'widgets/stats_showcase.dart';
import 'widgets/stats_monthly_prayer_card.dart';
import 'widgets/stats_monthly_other_progress.dart';
import 'widgets/stats_weekly_prayer_card.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/utils/showcase_route_guard.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';

part 'models/stats_section_type.dart';
part 'models/stats_view_model.dart';
part 'models/stats_view_mode.dart';
part 'providers/selected_stats_date_controller.dart';
part 'providers/selected_stats_mode_controller.dart';
part 'providers/selected_stats_owner_controller.dart';
part 'providers/stats_partner_providers.dart';
part 'providers/stats_screen_providers.dart';
part 'widgets/stats_owner_switcher.dart';
part 'widgets/stats_partner_info_card.dart';
part 'widgets/calendar/stats_calendar_day_cell.dart';
part 'widgets/calendar/stats_calendar_grid.dart';
part 'widgets/calendar/stats_calendar_header.dart';
part 'widgets/calendar/stats_calendar_legend.dart';
part 'widgets/calendar/stats_calendar_view.dart';
part 'widgets/charts/monthly_activity_strip.dart';
part 'widgets/charts/section_progress_breakdown.dart';
part 'widgets/charts/weekly_progress_strip.dart';
part 'widgets/day_detail/day_amal_record_card.dart';
part 'widgets/day_detail/day_detail_header.dart';
part 'widgets/day_detail/day_detail_modal.dart';
part 'widgets/day_detail/day_detail_section.dart';
part 'widgets/day_detail/day_detail_sheet.dart';
part 'widgets/day_detail/day_detail_summary_card.dart';
part 'widgets/day_detail/day_dhikr_record_card.dart';
part 'widgets/day_detail/day_kaza_record_card.dart';
part 'widgets/day_detail/day_prayer_record_card.dart';
part 'widgets/day_detail/day_reading_record_card.dart';
part 'widgets/day_detail/day_record_progress_bar.dart';
part 'widgets/day_detail/day_record_status_badge.dart';
part 'widgets/day_detail/day_reflection_record_card.dart';
part 'widgets/day_detail/period_comparison_card.dart';
part 'widgets/charts/weekly_highlights_card.dart';
part 'widgets/stats_date_navigator.dart';
part 'widgets/stats_empty_state.dart';
part 'widgets/stats_hero_summary_card.dart';
part 'widgets/stats_insight_card.dart';
part 'widgets/stats_kaza_balance_card.dart';
part 'widgets/stats_metric_strip.dart';
part 'widgets/stats_period_switcher.dart';
part 'widgets/stats_progress_ring.dart';
part 'widgets/stats_screen_header.dart';
part 'widgets/stats_section_card.dart';
part 'widgets/stats_section_grid.dart';
part 'widgets/stats_takbir_ula_card.dart';
part 'widgets/stats_weekly_breakdown.dart';

@visibleForTesting
String localizeStatsDigits(String text, String localeName) {
  return AppNumberFormatter.localizeDigits(text, localeName);
}

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  final ScrollController _scrollController = ScrollController();
  final Set<StatsShowcaseTab> _startedShowcaseTabs = <StatsShowcaseTab>{};
  bool _showcaseStartScheduled = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _resetScrollForReplay() async {
    if (!_scrollController.hasClients) {
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted || !_scrollController.hasClients) return;

    final position = _scrollController.position;
    if (position.pixels != position.minScrollExtent) {
      _scrollController.jumpTo(position.minScrollExtent);
    }

    // ListView lazily disposes off-screen showcase targets. Wait one complete
    // frame after jumping to the top so the first target is mounted again.
    await WidgetsBinding.instance.endOfFrame;
  }

  StatsShowcaseTab _showcaseTabFor(StatsViewMode mode) {
    return switch (mode) {
      StatsViewMode.today => StatsShowcaseTab.today,
      StatsViewMode.week => StatsShowcaseTab.week,
      StatsViewMode.month => StatsShowcaseTab.month,
    };
  }

  bool _resetReplayStateIfNeeded() {
    if (ref.read(pendingShowcaseReplayProvider) != ShowcaseTourId.stats) {
      return false;
    }

    // App Guide normalizes the Stats providers before navigating here.
    // Always clear the screen-local tab guard for an explicit replay so
    // Today, Week, and Month can each start again during the replay flow.
    _startedShowcaseTabs.clear();

    final today = AppDateUtils.dateOnly(DateTime.now());
    final mode = ref.read(selectedStatsModeProvider);
    final owner = ref.read(selectedStatsOwnerProvider);
    final date = AppDateUtils.dateOnly(ref.read(selectedStatsDateProvider));
    final friendId = ref.read(selectedStatsFriendConnectionIdProvider);
    final needsReset =
        mode != StatsViewMode.today ||
        owner != StatsOwner.me ||
        date != today ||
        friendId != null;

    if (!needsReset) return false;

    ref.read(selectedStatsModeProvider.notifier).select(StatsViewMode.today);
    ref.read(selectedStatsOwnerProvider.notifier).select(StatsOwner.me);
    ref.read(selectedStatsDateProvider.notifier).select(today);
    ref.read(selectedStatsFriendConnectionIdProvider.notifier).select(null);
    return true;
  }

  Future<void> _handleShowcaseStart({
    required StatsViewMode mode,
    required bool includeOwnerStep,
  }) async {
    // A retained Stats screen may hear the replay request while another route
    // is still visible. Do not consume or clear that request until Stats is
    // actually the active route.
    if (!mounted || !isRouteActive(context)) return;
    if (_resetReplayStateIfNeeded()) return;

    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final tab = _showcaseTabFor(mode);
    if (_startedShowcaseTabs.contains(tab)) return;

    final tourController = ref.read(showcaseTourControllerProvider);
    final config = StatsShowcase.config(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
    );

    final isReplay = pendingReplay == ShowcaseTourId.stats;
    if (!isReplay) {
      final shouldStart = await tourController.shouldAutoStart(config.tourId);
      if (!shouldStart || !mounted) return;
    }

    if (isReplay) {
      await _resetScrollForReplay();
      if (!mounted ||
          ref.read(pendingShowcaseReplayProvider) != ShowcaseTourId.stats) {
        return;
      }
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
    }

    _startedShowcaseTabs.add(tab);
    await tourController.startTour(context, config, force: isReplay);
  }

  void _scheduleShowcaseStart({
    required StatsViewMode mode,
    required AsyncValue<PeriodStatsReport> periodStats,
    required AsyncValue<partner.PartnerConnectionStatus> partnerStatus,
  }) {
    final report = periodStats.asData?.value;
    final partnerStatusReady = partnerStatus.hasValue || partnerStatus.hasError;
    final tab = _showcaseTabFor(mode);

    if (report == null ||
        !report.hasMeaningfulStatsData ||
        !partnerStatusReady ||
        _startedShowcaseTabs.contains(tab) ||
        _showcaseStartScheduled) {
      return;
    }

    final includeOwnerStep =
        partnerStatus.asData?.value.acceptedFriends.isNotEmpty ?? false;
    _showcaseStartScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _showcaseStartScheduled = false;
        return;
      }

      unawaited(
        _handleShowcaseStart(
          mode: mode,
          includeOwnerStep: includeOwnerStep,
        ).whenComplete(() {
          _showcaseStartScheduled = false;
        }),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(selectedStatsModeProvider);
    final showcaseTab = _showcaseTabFor(mode);
    final selectedOwner = ref.watch(selectedStatsOwnerProvider);
    final selectedDate = ref.watch(selectedStatsDateProvider);
    final normalizedDate = AppDateUtils.dateOnly(selectedDate);
    final today = AppDateUtils.dateOnly(DateTime.now());
    final statsRequest = StatsPeriodRequest(mode: mode, anchor: normalizedDate);
    final periodStats = ref.watch(statsPeriodProvider(statsRequest));
    final partnerStatus = ref.watch(statsPartnerStatusProvider);

    _scheduleShowcaseStart(
      mode: mode,
      periodStats: periodStats,
      partnerStatus: partnerStatus,
    );

    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.stats) {
        if (_resetReplayStateIfNeeded()) return;
        _scheduleShowcaseStart(
          mode: mode,
          periodStats: periodStats,
          partnerStatus: partnerStatus,
        );
      }
    });

    final acceptedFriends =
        partnerStatus.asData?.value.acceptedFriends ??
        const <partner.PartnerConnection>[];
    final selectedFriendConnectionId = ref.watch(
      selectedStatsFriendConnectionIdProvider,
    );

    partner.PartnerConnection? selectedFriend;
    if (acceptedFriends.isNotEmpty) {
      if (selectedFriendConnectionId != null) {
        selectedFriend = acceptedFriends
            .where((f) => f.id == selectedFriendConnectionId)
            .firstOrNull;
      }
      selectedFriend ??= acceptedFriends.first;
    }

    final hasAcceptedFriends = acceptedFriends.isNotEmpty;
    final effectiveOwner = hasAcceptedFriends ? selectedOwner : StatsOwner.me;

    final partnerRequest = selectedFriend == null
        ? null
        : StatsPartnerSnapshotRequest(
            friendUserId: selectedFriend.partnerUserId,
            mode: mode,
            anchor: normalizedDate,
          );

    final partnerSnapshot =
        effectiveOwner == StatsOwner.partner && partnerRequest != null
        ? ref.watch(statsPartnerSnapshotProvider(partnerRequest))
        : null;

    void selectDate(DateTime date) {
      ref.read(selectedStatsDateProvider.notifier).select(date);
    }

    void shiftDate(int direction) {
      final shifted = switch (mode) {
        StatsViewMode.today => normalizedDate.add(Duration(days: direction)),
        StatsViewMode.week => AppDateUtils.dateOnly(
          normalizedDate.add(Duration(days: 7 * direction)),
        ),
        StatsViewMode.month => AppDateUtils.shiftMonth(
          normalizedDate,
          direction,
        ),
      };
      selectDate(shifted);
    }

    return PremiumPageScaffold(
      scrollController: _scrollController,
      onRefresh: () async {
        if (effectiveOwner == StatsOwner.partner) {
          if (partnerRequest != null) {
            ref.invalidate(statsPartnerSnapshotProvider(partnerRequest));
          }
          try {
            if (partnerRequest != null) {
              await ref.read(
                statsPartnerSnapshotProvider(partnerRequest).future,
              );
            }
          } catch (_) {}
          return;
        }
        await ref.read(appSyncServiceProvider).requestSync();
        ref.invalidate(statsPeriodProvider);
      },
      header: StatsScreenHeader(
        dateLabel: _dateLabel(normalizedDate, l10n),
        onTodayPressed: () {
          ref
              .read(selectedStatsModeProvider.notifier)
              .select(StatsViewMode.today);
          selectDate(today);
        },
      ),
      children: [
        if (hasAcceptedFriends) ...[
          StatsShowcase.buildOwnerSwitcherTarget(
            context: context,
            tab: showcaseTab,
            includeOwnerStep: hasAcceptedFriends,
            child: StatsOwnerSwitcher(
              value: effectiveOwner,
              onChanged: (value) {
                ref.read(selectedStatsOwnerProvider.notifier).select(value);
                if (value == StatsOwner.partner &&
                    mode == StatsViewMode.month) {
                  ref
                      .read(selectedStatsModeProvider.notifier)
                      .select(StatsViewMode.week);
                }
              },
            ),
          ),
          if (effectiveOwner == StatsOwner.partner &&
              acceptedFriends.length > 1) ...[
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Container(
                decoration: BoxDecoration(
                  color: tokens.cardBackground,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: tokens.borderColor),
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedFriend?.id,
                    icon: const Icon(Icons.arrow_drop_down_rounded, size: 20),
                    isDense: true,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    items: acceptedFriends.map((friend) {
                      final name =
                          friend.partnerDisplayName?.trim() ??
                          friend.partnerEmail;
                      return DropdownMenuItem(
                        value: friend.id,
                        child: Text(
                          l10n.statsViewingPartnerNamed(
                            name.isNotEmpty ? name : friend.partnerEmail,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (id) {
                      if (id != null) {
                        ref
                            .read(
                              selectedStatsFriendConnectionIdProvider.notifier,
                            )
                            .select(id);
                      }
                    },
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
        ],
        // The leaderboard in short, only on one's own stats (the owner,
        // 2026-12-19; off until the beta, FeatureFlags.pointsLeaderboard).
        if (effectiveOwner == StatsOwner.me) const StatsLeaderboardCard(),
        StatsShowcase.buildPeriodTarget(
          context: context,
          tab: showcaseTab,
          includeOwnerStep: hasAcceptedFriends,
          child: StatsPeriodSwitcher(
            value: mode,
            isPartnerView: effectiveOwner == StatsOwner.partner,
            onChanged: (value) {
              ref.read(selectedStatsModeProvider.notifier).select(value);
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (effectiveOwner == StatsOwner.partner)
          _buildPartnerStatsContent(
            context: context,
            ref: ref,
            showcaseTab: showcaseTab,
            includeOwnerStep: hasAcceptedFriends,
            snapshot: partnerSnapshot,
            mode: mode,
            anchor: normalizedDate,
            onSelectedDate: selectDate,
            onPrevious: () => shiftDate(-1),
            onNext: () => shiftDate(1),
            onRefresh: () {
              if (partnerRequest != null) {
                ref.invalidate(statsPartnerSnapshotProvider(partnerRequest));
              }
            },
          )
        else
          periodStats.when(
            loading: () =>
                PremiumLoadingCard(accentColor: tokens.reportsAccent),
            error: (_, _) =>
                PremiumErrorCard(message: l10n.statsSomethingWentWrong),
            data: (report) {
              final viewModel = StatsViewModel.local(
                period: mode,
                report: report,
              );
              if (hasAcceptedFriends) {
                _publishMyStatsSnapshot(ref: ref, viewModel: viewModel);
              }
              return StatsViewContent(
                viewModel: viewModel,
                mode: mode,
                showcaseTab: showcaseTab,
                includeOwnerStep: hasAcceptedFriends,
                anchor: normalizedDate,
                onSelectedDate: selectDate,
                onPrevious: () => shiftDate(-1),
                onNext: () => shiftDate(1),
              );
            },
          ),
      ],
    );
  }
}

Widget _buildPartnerStatsContent({
  required BuildContext context,
  required WidgetRef ref,
  required StatsShowcaseTab showcaseTab,
  required bool includeOwnerStep,
  required AsyncValue<partner.PartnerStatsSnapshot>? snapshot,
  required StatsViewMode mode,
  required DateTime anchor,
  required ValueChanged<DateTime> onSelectedDate,
  required VoidCallback onPrevious,
  required VoidCallback onNext,
  required VoidCallback onRefresh,
}) {
  final l10n = AppLocalizations.of(context);
  if (snapshot == null) {
    return StatsPartnerMessageCard(message: l10n.partnerStatsNoFriend);
  }

  return snapshot.when(
    loading: () =>
        PremiumLoadingCard(accentColor: context.tokens.reportsAccent),
    error: (error, _) => StatsPartnerMessageCard(
      message: _partnerStatsErrorMessage(error, AppLocalizations.of(context)),
    ),
    data: (partnerSnapshot) {
      final viewModel = StatsViewModel.partner(
        snapshot: partnerSnapshot,
        period: mode,
      );
      return StatsViewContent(
        viewModel: viewModel,
        mode: mode,
        showcaseTab: showcaseTab,
        includeOwnerStep: includeOwnerStep,
        anchor: anchor,
        onSelectedDate: onSelectedDate,
        onPrevious: onPrevious,
        onNext: onNext,
        onRefreshPartner: onRefresh,
      );
    },
  );
}

class StatsViewContent extends StatelessWidget {
  const StatsViewContent({
    required this.viewModel,
    required this.mode,
    required this.showcaseTab,
    required this.includeOwnerStep,
    required this.anchor,
    required this.onSelectedDate,
    required this.onPrevious,
    required this.onNext,
    this.onRefreshPartner,
    super.key,
  });

  final StatsViewModel viewModel;
  final StatsViewMode mode;
  final StatsShowcaseTab showcaseTab;
  final bool includeOwnerStep;
  final DateTime anchor;
  final ValueChanged<DateTime> onSelectedDate;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onRefreshPartner;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final report = viewModel.report;
    final sectionStats = _visibleSectionStats(context, viewModel);
    final isEmptyPeriod = !report.hasMeaningfulStatsData;

    return Column(
      children: [
        if (viewModel.isPartnerView && onRefreshPartner != null) ...[
          StatsPartnerInfoCard(
            viewModel: viewModel,
            onRefresh: onRefreshPartner!,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        StatsShowcase.buildDayDetailSheetTarget(
          context: context,
          tab: showcaseTab,
          includeOwnerStep: includeOwnerStep,
          child: StatsDateNavigator(
            report: report,
            mode: mode,
            onPrevious: onPrevious,
            onNext: onNext,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (isEmptyPeriod) ...[
          const StatsEmptyState(),
          const SizedBox(height: AppSpacing.lg),
        ] else ...[
          if (mode != StatsViewMode.week) ...[
            StatsShowcase.buildHeroTarget(
              context: context,
              tab: showcaseTab,
              includeOwnerStep: includeOwnerStep,
              child: StatsHeroSummaryCard(report: report, mode: mode),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          StatsMainContent(
            mode: mode,
            showcaseTab: showcaseTab,
            viewModel: viewModel,
            includeOwnerStep: includeOwnerStep,
            anchor: anchor,
            onSelectedDate: onSelectedDate,
          ),
          if (!viewModel.isPartnerView) ...[
            const StatsKazaBalanceCard(),
            StatsTakbirUlaCard(
              startDate: report.startDate,
              endDate: report.endDate,
              mode: mode,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          StatsShowcase.buildInsightTarget(
            context: context,
            tab: showcaseTab,
            includeOwnerStep: includeOwnerStep,
            child: StatsInsightCard(
              message: _simpleInsight(mode, report, sectionStats, l10n),
              icon: Icons.lightbulb_outline_rounded,
              accent: tokens.reportsAccent,
            ),
          ),
        ],
      ],
    );
  }
}

class StatsTodayContent extends ConsumerWidget {
  const StatsTodayContent({
    required this.viewModel,
    required this.showcaseTab,
    required this.includeOwnerStep,
    required this.anchor,
    super.key,
  });
  final StatsViewModel viewModel;
  final StatsShowcaseTab showcaseTab;
  final bool includeOwnerStep;
  final DateTime anchor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (viewModel.isPartnerView) {
      return const SizedBox.shrink();
    }

    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final report = viewModel.report;
    final yesterdayStats = ref.watch(
      statsPeriodProvider(
        StatsPeriodRequest(
          mode: StatsViewMode.today,
          anchor: anchor.subtract(const Duration(days: 1)),
        ),
      ),
    );
    final dayDetailAsync = ref.watch(statsDayDetailProvider(anchor));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!viewModel.isPartnerView) ...[
          StatsShowcase.buildComparisonTarget(
            context: context,
            tab: showcaseTab,
            includeOwnerStep: includeOwnerStep,
            child: yesterdayStats.when(
              data: (prevReport) => PeriodComparisonCard(
                currentProgress: report.overallProgress,
                previousProgress: prevReport.overallProgress,
                periodName: l10n.statsPeriodYesterday,
                // Today is not over: a lower number is not yet a drop.
                inProgress:
                    AppDateUtils.dateOnly(anchor) ==
                    AppDateUtils.dateOnly(DateTime.now()),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        Row(
          children: [
            Text(
              l10n.statsShowcaseTodayTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            IconButton(
              icon: Icon(
                Icons.info_outline_rounded,
                color: tokens.textSecondary,
              ),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: tokens.cardBackground,
                    title: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: tokens.primaryAccent,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          l10n.statsDialogInfoTitle,
                          style: TextStyle(color: tokens.textPrimary),
                        ),
                      ],
                    ),
                    content: Text(
                      l10n.statsTodayInfoTooltip,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          l10n.statsDialogOkBtn,
                          style: TextStyle(color: tokens.primaryAccent),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        StatsShowcase.buildTodayTarget(
          context: context,
          tab: showcaseTab,
          includeOwnerStep: includeOwnerStep,
          child: dayDetailAsync.when(
            data: (detail) => DayDetailAccordions(
              report: detail,
              showReflection: false,
              showKaza: false,
            ),
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, stack) => const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

class StatsWeekContent extends ConsumerWidget {
  const StatsWeekContent({
    required this.viewModel,
    required this.showcaseTab,
    required this.includeOwnerStep,
    required this.anchor,
    super.key,
  });
  final StatsViewModel viewModel;
  final StatsShowcaseTab showcaseTab;
  final bool includeOwnerStep;
  final DateTime anchor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final report = viewModel.report;
    final sectionStats = _visibleSectionStats(context, viewModel);
    final previousWeekStats = ref.watch(
      statsPeriodProvider(
        StatsPeriodRequest(
          mode: StatsViewMode.week,
          anchor: anchor.subtract(const Duration(days: 7)),
        ),
      ),
    );

    return Column(
      children: [
        if (!viewModel.isPartnerView) ...[
          previousWeekStats.when(
            data: (prevReport) => PeriodComparisonCard(
              currentProgress: report.overallProgress,
              previousProgress: prevReport.overallProgress,
              periodName: l10n.statsPeriodPreviousWeek,
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        StatsShowcase.buildWeeklyTrendTarget(
          context: context,
          tab: showcaseTab,
          includeOwnerStep: includeOwnerStep,
          child: WeeklyProgressTrendCard(days: report.days),
        ),
        const SizedBox(height: AppSpacing.md),
        StatsShowcase.buildWeeklyConsistencyTarget(
          context: context,
          tab: showcaseTab,
          includeOwnerStep: includeOwnerStep,
          child: WeeklyCategoryConsistencyCard(days: report.days),
        ),
        const SizedBox(height: AppSpacing.md),
        WeeklyHighlightsCard(days: report.days),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Text(
              l10n.statsHeroWeekTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            IconButton(
              icon: Icon(
                Icons.info_outline_rounded,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: Theme.of(context).cardColor,
                    title: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: Theme.of(context).primaryColor,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          l10n.statsDialogInfoTitle,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    content: Text(
                      l10n.statsWeeklyInfoTooltip,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          l10n.statsDialogOkBtn,
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        StatsWeeklyBreakdown(report: report, sectionStats: sectionStats),
      ],
    );
  }
}

class StatsMonthContent extends ConsumerWidget {
  const StatsMonthContent({
    required this.viewModel,
    required this.showcaseTab,
    required this.includeOwnerStep,
    required this.anchor,
    required this.onSelectedDate,
    super.key,
  });
  final StatsViewModel viewModel;
  final StatsShowcaseTab showcaseTab;
  final bool includeOwnerStep;
  final DateTime anchor;
  final ValueChanged<DateTime> onSelectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final report = viewModel.report;
    final previousMonthStats = ref.watch(
      statsPeriodProvider(
        StatsPeriodRequest(
          mode: StatsViewMode.month,
          anchor: DateTime(anchor.year, anchor.month - 1),
        ),
      ),
    );

    return Column(
      children: [
        if (!viewModel.isPartnerView) ...[
          previousMonthStats.when(
            data: (prevReport) => PeriodComparisonCard(
              currentProgress: report.overallProgress,
              previousProgress: prevReport.overallProgress,
              periodName: l10n.statsPeriodPreviousMonth,
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        StatsShowcase.buildMonthlyCalendarTarget(
          context: context,
          tab: showcaseTab,
          includeOwnerStep: includeOwnerStep,
          child: MonthlyActivityCalendar(
            days: report.days,
            onSelected: viewModel.isPartnerView
                ? null
                : (date) {
                    onSelectedDate(date);
                    _showDayDetailModal(context, date);
                  },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        StatsShowcase.buildMonthlyPrayerTarget(
          context: context,
          tab: showcaseTab,
          includeOwnerStep: includeOwnerStep,
          child: StatsMonthlyPrayerCard(report: report),
        ),
        const SizedBox(height: AppSpacing.md),
        StatsMonthlyOtherProgress(report: report),
      ],
    );
  }
}

class StatsCalendarContent extends ConsumerWidget {
  const StatsCalendarContent({
    required this.report,
    required this.anchor,
    required this.onSelectedDate,
    this.enableDayDetail = true,
    super.key,
  });
  final PeriodStatsReport report;
  final DateTime anchor;
  final ValueChanged<DateTime> onSelectedDate;
  final bool enableDayDetail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visibleMonth = DateTime(anchor.year, anchor.month);

    return StatsCalendarView(
      visibleMonth: visibleMonth,
      selectedDate: anchor,
      days: report.days,
      onSelected: (date) {
        onSelectedDate(date);
        if (enableDayDetail) {
          _showDayDetailModal(context, date);
        }
      },
    );
  }
}

class StatsMainContent extends ConsumerWidget {
  const StatsMainContent({
    required this.mode,
    required this.showcaseTab,
    required this.viewModel,
    required this.includeOwnerStep,
    required this.anchor,
    required this.onSelectedDate,
    super.key,
  });

  final StatsViewMode mode;
  final StatsShowcaseTab showcaseTab;
  final StatsViewModel viewModel;
  final bool includeOwnerStep;
  final DateTime anchor;
  final ValueChanged<DateTime> onSelectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (mode) {
      StatsViewMode.today => StatsTodayContent(
        viewModel: viewModel,
        showcaseTab: showcaseTab,
        includeOwnerStep: includeOwnerStep,
        anchor: anchor,
      ),
      StatsViewMode.week => StatsWeekContent(
        viewModel: viewModel,
        showcaseTab: showcaseTab,
        includeOwnerStep: includeOwnerStep,
        anchor: anchor,
      ),
      StatsViewMode.month => StatsMonthContent(
        viewModel: viewModel,
        showcaseTab: showcaseTab,
        includeOwnerStep: includeOwnerStep,
        anchor: anchor,
        onSelectedDate: onSelectedDate,
      ),
    };
  }
}

void _publishMyStatsSnapshot({
  required WidgetRef ref,
  required StatsViewModel viewModel,
}) {
  if (viewModel.isPartnerView) return;
  final period = _statsPeriodForMode(viewModel.period);
  final summaryDate = normalizedPartnerStatsSummaryDate(
    mode: viewModel.period,
    anchor: viewModel.report.startDate,
    reportStartDate: viewModel.report.startDate,
  );
  final key =
      '${period.rpcValue}|${partner.formatPartnerSummaryDate(summaryDate)}|${viewModel.publishFingerprint}';
  ref
      .read(_statsSnapshotPublisherProvider)
      .publishOnce(
        key: key,
        publish: () {
          return ref
              .read(partnerSharingRepositoryProvider)
              .publishMyStatsSnapshot(
                period: period,
                summaryDate: summaryDate,
                payload: viewModel.toSafeSnapshotPayload(),
              );
        },
      );
}

String _partnerStatsErrorMessage(Object error, AppLocalizations l10n) {
  if (error is PartnerSharingException) {
    return switch (error.reason) {
      PartnerSharingFailureReason.noInternet => l10n.partnerStatsNoInternet,
      PartnerSharingFailureReason.snapshotUnavailable =>
        l10n.partnerStatsNotAvailable,
      PartnerSharingFailureReason.noAcceptedPartner =>
        l10n.partnerStatsNoFriend,
      PartnerSharingFailureReason.notSignedIn => l10n.partnerStatsNoFriend,
      _ => error.message,
    };
  }
  return l10n.partnerStatsGenericError;
}

List<CalendarDaySummary> _effectiveReportDays(PeriodStatsReport report) {
  final now = DateTime.now();
  final todayOnly = DateTime(now.year, now.month, now.day);
  final end = report.endDate.isBefore(todayOnly) ? report.endDate : todayOnly;

  final nonFutureDays = report.days
      .where((day) => !day.date.isAfter(end))
      .toList();

  final count = report.totalDays.clamp(0, nonFutureDays.length).toInt();

  return nonFutureDays.skip(nonFutureDays.length - count).toList();
}

List<StatsSectionStat> _visibleSectionStats(
  BuildContext context,
  StatsViewModel viewModel,
) {
  final stats = statsSectionStats(
    context,
    _effectiveReportDays(viewModel.report),
  );
  if (!viewModel.isPartnerView) return stats;
  return stats
      .where((stat) => stat.type != StatsSectionType.reflection)
      .toList(growable: false);
}

String _heroTitle(StatsViewMode mode, AppLocalizations l10n) {
  return switch (mode) {
    StatsViewMode.today => l10n.statsHeroTodayTitle,
    StatsViewMode.week => l10n.statsHeroWeekTitle,
    StatsViewMode.month => l10n.statsHeroMonthTitle,
  };
}

String _heroSubtitle(
  StatsViewMode mode,
  PeriodStatsReport report,
  AppLocalizations l10n,
) {
  return switch (mode) {
    StatsViewMode.today => AppTimeFormatter.localizeDigits(
      l10n.statsTargetsCompleted(report.completedCount, report.targetCount),
      l10n.localeName,
    ),
    StatsViewMode.week => AppTimeFormatter.localizeDigits(
      l10n.statsActiveDaysOutOf(report.activeDays, report.totalDays),
      l10n.localeName,
    ),
    StatsViewMode.month => AppTimeFormatter.localizeDigits(
      l10n.statsProgressDays(report.activeDays, l10n.statsPeriodThisMonth),
      l10n.localeName,
    ),
  };
}

String _heroMessage(
  StatsViewMode mode,
  PeriodStatsReport report,
  AppLocalizations l10n,
) {
  final encouragement = _encouragementFor(report.overallProgress, l10n);
  return switch (mode) {
    StatsViewMode.today => encouragement,
    StatsViewMode.week => AppTimeFormatter.localizeDigits(
      l10n.statsCurrentStreakDays(report.currentStreak, encouragement),
      l10n.localeName,
    ),
    StatsViewMode.month => AppTimeFormatter.localizeDigits(
      l10n.statsBestStreakDays(report.bestStreak, encouragement),
      l10n.localeName,
    ),
  };
}

String _simpleInsight(
  StatsViewMode mode,
  PeriodStatsReport report,
  List<StatsSectionStat> stats,
  AppLocalizations l10n,
) {
  if (report.activeDays == 0 || report.targetCount == 0) {
    return l10n.statsStartSmallToday;
  }

  // Kaza is a debt being paid off, not a section of the day: it does not
  // count as the "strongest section" (a week of 1/1 kaza read as the best).
  final strongest = stats
      .where((stat) => stat.progress > 0 && stat.type != StatsSectionType.kaza)
      .fold<StatsSectionStat?>(null, (best, stat) {
        if (best == null || stat.progress > best.progress) return stat;
        return best;
      });
  if (strongest != null && strongest.progress >= 0.5) {
    return l10n.statsStrongestSection(
      _periodInsightRange(mode, l10n),
      strongest.type.label(l10n),
    );
  }
  return AppTimeFormatter.localizeDigits(
    l10n.statsProgressDays(report.activeDays, _periodInsightRange(mode, l10n)),
    l10n.localeName,
  );
}

String _periodInsightRange(StatsViewMode mode, AppLocalizations l10n) {
  return switch (mode) {
    StatsViewMode.today => l10n.statsPeriodToday,
    StatsViewMode.week => l10n.statsPeriodThisWeek,
    StatsViewMode.month => l10n.statsPeriodThisMonth,
  };
}

String _previousTooltip(StatsViewMode mode, AppLocalizations l10n) {
  return switch (mode) {
    StatsViewMode.today => l10n.statsPreviousDay,
    StatsViewMode.week => l10n.statsPreviousWeek,
    StatsViewMode.month => l10n.statsPreviousMonth,
  };
}

String _nextTooltip(StatsViewMode mode, AppLocalizations l10n) {
  return switch (mode) {
    StatsViewMode.today => l10n.statsNextDay,
    StatsViewMode.week => l10n.statsNextWeek,
    StatsViewMode.month => l10n.statsNextMonth,
  };
}

String _periodTitle(
  StatsViewMode mode,
  PeriodStatsReport report,
  AppLocalizations l10n,
) {
  return switch (mode) {
    StatsViewMode.today => _dateLabel(report.startDate, l10n),
    StatsViewMode.week =>
      '${_dateLabel(report.startDate, l10n)} - ${_dateLabel(report.endDate, l10n)}',
    StatsViewMode.month => _monthLabel(report.startDate, l10n),
  };
}

String _periodSubtitle(StatsViewMode mode, AppLocalizations l10n) {
  return switch (mode) {
    StatsViewMode.today => l10n.statsGentleDayLook,
    StatsViewMode.week => l10n.statsWeeklyRhythm,
    StatsViewMode.month => l10n.statsMonthlySubtitle,
  };
}

String _encouragementFor(double progress, AppLocalizations l10n) {
  if (progress >= 1) return l10n.statsEncouragementPerfect;
  if (progress >= 0.65) return l10n.statsEncouragementStrong;
  if (progress > 0) return l10n.statsEncouragementPartial;
  return l10n.statsEncouragementStartSmall;
}

String _dateLabel(DateTime date, AppLocalizations l10n) {
  return intl.DateFormat.yMMMMd(l10n.localeName).format(date);
}

String _monthLabel(DateTime date, AppLocalizations l10n) {
  return intl.DateFormat.yMMMM(l10n.localeName).format(date);
}

String _weekdayShort(DateTime date, AppLocalizations l10n) {
  return intl.DateFormat('EEEEE', l10n.localeName).format(date);
}

String _targetLabel(double? target, String? unit, AppLocalizations l10n) {
  if (target == null || target <= 0) return l10n.statsOpenTarget;
  return _numberWithUnit(target, unit, l10n);
}

String _completedValueLabel(
  double value,
  String? unit,
  bool isCompleted, {
  required String fallbackUnit,
  required AppLocalizations l10n,
}) {
  if (unit == null || unit.isEmpty) {
    return isCompleted ? '1 $fallbackUnit' : '0 $fallbackUnit';
  }
  return _numberWithUnit(value, unit, l10n);
}

String _numberWithUnit(num value, String? unit, AppLocalizations l10n) {
  final number = _compactNumber(value);
  final suffix = unit == null || unit.isEmpty
      ? ''
      : ' ${_localizedUnit(unit, l10n)}';
  return '$number$suffix';
}

String _compactNumber(num value) {
  if (value % 1 == 0) return value.round().toString();
  return value.toStringAsFixed(1);
}

String _localizedUnit(String unit, AppLocalizations l10n) {
  return switch (unit) {
    'pages' => l10n.pages,
    'minutes' => l10n.minutes,
    'ayah' => l10n.ayah,
    'surah' => l10n.surah,
    'juz' => l10n.juz,
    'chapters' => l10n.chapters,
    'hadith_count' => l10n.hadithCount,
    'times' || 'count' => l10n.statsTimesUnit,
    _ => unit,
  };
}

String _statusText(String? status, AppLocalizations l10n) {
  return switch (status) {
    null || '' || 'not_marked' => l10n.statsNotMarked,
    'prayed' => l10n.prayed,
    'kaza' => l10n.kaza,
    'missed' => l10n.missed,
    'excused' => l10n.excused,
    'on_time' => l10n.onTime,
    'late_within_time' => l10n.late,
    'not_applicable' => l10n.notApplicable,
    'congregation' => l10n.congregation,
    'congregation_masbuq' => l10n.fardMasbuq,
    'alone' => l10n.alone,
    'prayed_jumuah' => l10n.jumuahWithCongregation,
    'prayed_dhuhr_instead' => l10n.dhuhrPrayedInstead,
    'completed' => l10n.statsCompleted,
    'partial' => l10n.statsPartial,
    'empty' => l10n.statsEmpty,
    'clean_day' => l10n.cleanDay,
    'resisted' => l10n.resisted,
    'struggled' => l10n.struggled,
    'repented' => l10n.repented,
    'needs_reflection' => l10n.needsReflection,
    'overcome' || 'overcame' || 'is_overcome' => l10n.statsOvercome,
    _ => _titleCase(status),
  };
}

String _prayerNameLabel(String prayerName, AppLocalizations l10n) {
  return switch (prayerName) {
    'fajr' => l10n.fajr,
    'dhuhr' => l10n.dhuhr,
    'asr' => l10n.asr,
    'maghrib' => l10n.maghrib,
    'isha' => l10n.isha,
    _ => _titleCase(prayerName),
  };
}

String _titleCase(String value) {
  if (value.isEmpty) return value;
  final words = value.replaceAll('_', ' ').split(' ');
  return words
      .where((word) => word.isNotEmpty)
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

double _ratio(num completed, num target) {
  if (target <= 0) return 0;
  return (completed / target).clamp(0.0, 1.0).toDouble();
}

bool _isSameDay(DateTime first, DateTime second) {
  return first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

bool _isPrayerMissed(DayPrayerRecord record) {
  return record.isJumuah
      ? record.jumuahStatus == JumuahStatus.missed.value
      : record.fardStatus == FardStatus.missed.value;
}

DayRecordStatus _progressStatus({
  required bool isCompleted,
  required bool isPartial,
  required DateTime? loggedAt,
}) {
  if (isCompleted) return DayRecordStatus.completed;
  if (isPartial) return DayRecordStatus.partial;
  if (loggedAt != null) return DayRecordStatus.partial;
  return DayRecordStatus.notMarked;
}
