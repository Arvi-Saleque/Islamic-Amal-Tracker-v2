import 'package:go_router/go_router.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_enums.dart';
import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../data/reminder_reliability_service.dart';
import '../data/today_reminder_occurrences.dart';
import 'providers/reminders_providers.dart';
import 'reminder_sheet.dart';
import '../data/reminder_presets.dart' show tahajjudReminderMinutesBeforeFajr;
import '../data/reminder_repository.dart';
import '../../routine_times/presentation/item_reminder_sheet.dart';
import '../../routine_times/routine_times_providers.dart';
import '../../tracker/data/tracker_repository.dart';
import '../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import 'widgets/core_reminder_group_sheet.dart';

import 'controllers/reminder_sheet_submit_controller.dart';

import 'widgets/reminder_reliability_card.dart';
import 'widgets/reminder_schedule_helpers.dart';
import 'widgets/next_reminder_focus_card.dart';
import 'widgets/reminders_showcase.dart';
import 'widgets/reminder_hub_header.dart';
import 'widgets/reminder_summary_card.dart';

import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../settings/presentation/widgets/full_screen_reminder_settings_card.dart';
import '../../../core/platform/app_platform.dart';
import '../../quran/presentation/quran_navigation.dart';
import '../../quran/presentation/widgets/quran_reminder_sheet.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _showcaseChecked = false;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _handleShowcaseStart();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final tabParam = GoRouterState.of(context).uri.queryParameters['tab'];
      if (tabParam == 'setup' && _tabController.index != 2) {
        _tabController.index = 2;
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _handleShowcaseStart() {
    if (!mounted) return;
    final rulesAsync = ref.read(allRemindersProvider);
    final todayAsync = ref.read(todayReminderOccurrencesProvider);
    final reliabilityAsync = ref.read(reminderReliabilityStatusProvider);

    if (!rulesAsync.hasValue ||
        !todayAsync.hasValue ||
        !reliabilityAsync.hasValue) {
      return;
    }

    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    if (pendingReplay != ShowcaseTourId.reminders && _showcaseChecked) return;
    _showcaseChecked = true;

    final tourController = ref.read(showcaseTourControllerProvider);
    final config = RemindersShowcase.config(context);

    if (pendingReplay == ShowcaseTourId.reminders) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      _tabController.index = 0;
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    ref.watch(reminderCategoriesBootstrapProvider);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final todayAsync = ref.watch(todayReminderOccurrencesProvider);

    int todayCount = 0;
    int upcomingCount = 0;
    int doneCount = 0;
    todayAsync.whenData((data) {
      todayCount = data.upcoming.length + data.earlier.length;
      upcomingCount = data.upcoming.length;
      doneCount = data.earlier.length;
    });

    ref.listen(allRemindersProvider, (previous, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleShowcaseStart();
        });
      }
    });

    ref.listen(todayReminderOccurrencesProvider, (previous, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleShowcaseStart();
        });
      }
    });

    ref.listen(reminderReliabilityStatusProvider, (previous, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleShowcaseStart();
        });
      }
    });
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.reminders) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleShowcaseStart();
        });
      }
    });

    return PremiumPageScaffold(
      padding: EdgeInsets.zero,
      background: IgnorePointer(
        ignoring: true,
        child: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.8, -0.6),
              radius: 1.2,
              colors: [
                tokens.primaryAccent.withValues(alpha: isDark ? 0.08 : 0.04),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.pagePadding,
              tokens.pagePadding,
              tokens.pagePadding,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ReminderHubHeader(),
                const SizedBox(height: AppSpacing.sm),
                ReminderSummaryCard(
                  todayCount: todayCount,
                  upcomingCount: upcomingCount,
                  doneCount: doneCount,
                  tokens: tokens,
                  isDark: isDark,
                ),
                const SizedBox(height: AppSpacing.md),
                RemindersShowcase.buildTabsTarget(
                  context: context,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tokens.cardBackgroundSoft,
                      borderRadius: BorderRadius.circular(tokens.pillRadius),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      padding: const EdgeInsets.all(2),
                      labelColor: tokens.primaryAccent,
                      unselectedLabelColor: tokens.textSecondary,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        color: tokens.cardBackground,
                        borderRadius: BorderRadius.circular(tokens.pillRadius),
                        boxShadow: context.lightShadows([
                          BoxShadow(
                            color: tokens.shadowColor.withValues(
                              alpha: isDark ? 0.08 : 0.04,
                            ),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ]),
                      ),
                      dividerColor: Colors.transparent,
                      tabs: [
                        Tab(text: l10n.reminderTabToday),
                        Tab(
                          text: l10n.manageTabLabel,
                        ), // Renamed from "Reminders"
                        Tab(text: l10n.reminderTabSetup),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: AnimatedBuilder(
              animation: _tabController,
              builder: (context, _) {
                return IndexedStack(
                  index: _tabController.index,
                  children: [
                    _buildTodayTab(context, tokens),
                    _buildRemindersTab(context, tokens),
                    _buildSetupTab(context),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabList({required List<Widget> children}) {
    final tokens = context.tokens;
    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(appSyncServiceProvider).requestSync();
        ref.invalidate(allRemindersProvider);
        ref.invalidate(todayReminderOccurrencesProvider);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          tokens.pagePadding,
          0,
          tokens.pagePadding,
          kIamBottomNavHeight + 24.0,
        ),
        children: children,
      ),
    );
  }

  Widget _buildTodayTab(BuildContext context, AppThemeTokens tokens) {
    final l10n = AppLocalizations.of(context);
    final todayAsync = ref.watch(todayReminderOccurrencesProvider);

    return _buildTabList(
      children: [
        todayAsync.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.primaryAccent),
          error: (e, _) =>
              PremiumErrorCard(message: l10n.errorLoadingReminders),
          data: (result) {
            final hasUpcoming = result.upcoming.isNotEmpty;

            if (!hasUpcoming && result.earlier.isEmpty) {
              return RemindersShowcase.buildTimelineTarget(
                context: context,
                onNext: () => _tabController.animateTo(1),
                child: PremiumEmptyState(
                  icon: Icons.notifications_off_outlined,
                  title: l10n.reminderNoNextReminderToday,
                  body: l10n.reminderNoUpcomingToday,
                  accentColor: tokens.primaryAccent,
                  action: FilledButton.icon(
                    onPressed: () =>
                        _openCustomReminderFlow(context: context, ref: ref),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.addCustomReminder),
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.primaryAccent,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                ),
              );
            }

            final nextOccurrence = hasUpcoming ? result.upcoming.first : null;
            final upcomingTimeline = hasUpcoming
                ? result.upcoming.skip(1).toList()
                : <TodayReminderOccurrence>[];

            final completedTimeline = result.earlier.toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RemindersShowcase.buildTimelineTarget(
                  context: context,
                  onNext: () => _tabController.animateTo(1),
                  child: NextReminderFocusCard(occurrence: nextOccurrence),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (result.hasUnresolvedPrayerRelativeReminders) ...[
                  _buildPrayerLocationWarning(context, tokens),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (upcomingTimeline.isNotEmpty) ...[
                  _buildSectionTitle(
                    context: context,
                    title: l10n.upcomingToday,
                    accent: tokens.primaryAccent,
                    compact: true,
                    // Only the list below; the next one has its own card.
                    count: upcomingTimeline.length,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _buildTodayOccurrences(
                    context,
                    upcomingTimeline,
                    tokens,
                    emptyMessage: l10n.reminderNoUpcomingToday,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (completedTimeline.isNotEmpty) ...[
                  _buildSectionTitle(
                    context: context,
                    title: l10n.completedToday,
                    accent: tokens.successColor,
                    compact: true,
                    count: completedTimeline.length,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _buildTodayOccurrences(
                    context,
                    completedTimeline,
                    tokens,
                    emptyMessage: '',
                    earlier: true,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildPrayerLocationWarning(
    BuildContext context,
    AppThemeTokens tokens,
  ) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.warningColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.warningColor.withValues(alpha: 0.24)),
      ),
      child: Row(
        children: [
          Icon(Icons.location_off_outlined, color: tokens.warningColor),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              l10n.reminderPrayerLocationWarning,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayOccurrences(
    BuildContext context,
    List<TodayReminderOccurrence> occurrences,
    AppThemeTokens tokens, {
    required String emptyMessage,
    bool earlier = false,
  }) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (occurrences.isEmpty) {
      return _buildEmptyInfoRow(
        context: context,
        icon: earlier ? Icons.history_rounded : Icons.calendar_today_rounded,
        message: emptyMessage,
        tokens: tokens,
      );
    }

    return Column(
      children: occurrences.map((occ) {
        final targetType = reminderTargetTypeFor(occ.rule);
        final accent = _getAccentColor(targetType, tokens);
        final time = AppTimeFormatter.formatTimeOfDay(
          TimeOfDay.fromDateTime(occ.triggerAt),
          Localizations.localeOf(context).languageCode,
        );
        final relative = formatReminderRelativeTime(
          l10n,
          occ.remaining,
          past: earlier,
        );
        final definition = formatReminderRuleDefinitionSummary(
          context,
          occ.rule,
        );
        final delivery = formatReminderDeliveryLabelFromValue(
          l10n,
          occ.rule.deliveryMode,
        );

        final title = getLocalizedCoreReminderTitle(
          context,
          occ.rule.titleKey,
          occ.rule.title,
        );

        final isMissed = occ.status == TodayReminderStatus.missed;
        final isCompleted = occ.status == TodayReminderStatus.completed;

        final Color badgeColor = switch (occ.deliveryMode) {
          DeliveryMode.silentNotification => tokens.textSecondary,
          DeliveryMode.gentleBeep => tokens.warningColor,
          DeliveryMode.silentFullScreen => tokens.warningColor,
          DeliveryMode.gentleFullScreen => tokens.warningColor,
          DeliveryMode.strongAlarm => tokens.dangerColor,
        };

        return Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            boxShadow: context.lightShadows([
              BoxShadow(
                color: tokens.shadowColor.withValues(
                  alpha: isDark ? 0.08 : 0.03,
                ),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ]),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                if (isCompleted)
                  Icon(
                    Icons.check_circle_outline_rounded,
                    color: tokens.successColor,
                    size: 28,
                  )
                else
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_getIcon(targetType), color: accent, size: 20),
                  ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        definition,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                if (!isCompleted)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        time,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        relative,
                        style: TextStyle(
                          color: isMissed ? tokens.warningColor : accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    time,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (!isCompleted) ...[
                  const SizedBox(width: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(tokens.pillRadius),
                      border: Border.all(
                        color: badgeColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      delivery,
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRemindersTab(BuildContext context, AppThemeTokens tokens) {
    final rulesAsync = ref.watch(allRemindersProvider);
    final l10n = AppLocalizations.of(context);

    return _buildTabList(
      children: [
        // Quran ayahs the user asked to be reminded of (one time each).
        QuranAyahRemindersSection(
          onOpen: (ayah) => openQuranReader(context, ayah, highlight: true),
        ),
        rulesAsync.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.primaryAccent),
          error: (e, _) =>
              PremiumErrorCard(message: l10n.errorLoadingReminders),
          data: (allRules) {
            final activeRules = allRules
                .where((r) => r.deletedAt == null)
                .toList();
            final coreRules = activeRules.where((r) => r.isCore).toList();
            final customRules = activeRules.where((r) => !r.isCore).toList();

            final prayerRules = coreRules
                .where((r) => r.targetType == ReminderTargetType.prayer.value)
                .toList();
            final dhikrRules = coreRules
                .where(
                  (r) =>
                      r.titleKey != null &&
                          (r.titleKey!.contains('azkar') ||
                              r.titleKey!.contains('dhikr')) ||
                      r.targetType == 'azkar',
                )
                .toList();
            final amalRules = coreRules
                .where(
                  (r) =>
                      r.titleKey != null &&
                          r.titleKey!.contains('night_amal') ||
                      r.targetType == 'amal' ||
                      r.id == 'core_night_amal',
                )
                .toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RemindersShowcase.buildPresetsTarget(
                  context: context,
                  onPrevious: () => _tabController.animateTo(0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildManageSectionHeader(
                        context: context,
                        title: l10n.recommendedPresets,
                        subtitle: l10n.recommendedPresetsDesc,
                        accent: tokens.primaryAccent,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _buildQuickActionChip(
                            context: context,
                            label: l10n.presetTahajjud,
                            icon: Icons.nights_stay_rounded,
                            accent: tokens.prayer,
                            onTap: () => _openPresetReminderFlow(
                              context: context,
                              ref: ref,
                              title: l10n.presetTahajjud,
                              icon: Icons.nights_stay_rounded,
                              accentColor: tokens.prayer,
                              note: l10n.tahajjudWakeupPresetNote,
                              initialScheduleType:
                                  ReminderScheduleType.beforePrayerStart.value,
                              initialPrayerAnchor: PrayerName.fajr.value,
                              initialOffsetMinutes:
                                  tahajjudReminderMinutesBeforeFajr,
                              initialDeliveryMode: DeliveryMode.strongAlarm,
                            ),
                          ),
                          _buildQuickActionChip(
                            context: context,
                            label: l10n.presetSurahWaqiah,
                            icon: Icons.menu_book_rounded,
                            accent: tokens.dhikr,
                            onTap: () => _openAmalPresetReminder(
                              context: context,
                              amalKey: 'surah_waqiah_reminder',
                              title: l10n.presetSurahWaqiah,
                              icon: Icons.menu_book_rounded,
                              accentColor: tokens.dhikr,
                              note: l10n.presetSurahWaqiahNote,
                              initialScheduleType:
                                  ReminderScheduleType.afterPrayerStart.value,
                              initialPrayerAnchor: PrayerName.maghrib.value,
                              initialOffsetMinutes: 20,
                              initialDeliveryMode: DeliveryMode.gentleBeep,
                            ),
                          ),
                          _buildQuickActionChip(
                            context: context,
                            label: l10n.presetSurahYasin,
                            icon: Icons.menu_book_rounded,
                            accent: tokens.dhikr,
                            onTap: () => _openAmalPresetReminder(
                              context: context,
                              amalKey: 'surah_yasin_reminder',
                              title: l10n.presetSurahYasin,
                              icon: Icons.menu_book_rounded,
                              accentColor: tokens.dhikr,
                              note: l10n.presetSurahYasinNote,
                              initialScheduleType:
                                  ReminderScheduleType.afterPrayerStart.value,
                              initialPrayerAnchor: PrayerName.fajr.value,
                              initialOffsetMinutes: 30,
                              initialDeliveryMode: DeliveryMode.gentleBeep,
                            ),
                          ),
                          _buildQuickActionChip(
                            context: context,
                            label: l10n.presetSurahMulk,
                            icon: Icons.nightlight_round,
                            accent: tokens.amal,
                            onTap: () => _openAmalPresetReminder(
                              context: context,
                              amalKey: 'read_surah_mulk',
                              title: l10n.presetSurahMulk,
                              icon: Icons.nightlight_round,
                              accentColor: tokens.amal,
                              note: l10n.presetSurahMulkNote,
                              beforeSleep: true,
                              initialDeliveryMode: DeliveryMode.gentleBeep,
                            ),
                          ),
                          _buildQuickActionChip(
                            context: context,
                            label: l10n.presetEndDayIstighfar,
                            icon: Icons.self_improvement_rounded,
                            accent: tokens.amal,
                            onTap: () => _openPresetReminderFlow(
                              context: context,
                              ref: ref,
                              title: l10n.presetEndDayIstighfar,
                              icon: Icons.self_improvement_rounded,
                              accentColor: tokens.amal,
                              note: l10n.presetNoteIstighfar,
                              initialScheduleType:
                                  ReminderScheduleType.fixedTime.value,
                              initialHour: 22,
                              initialMinute: 30,
                              initialDeliveryMode:
                                  DeliveryMode.silentNotification,
                            ),
                          ),
                          _buildQuickActionChip(
                            context: context,
                            label: l10n.presetDailySadaqah,
                            icon: Icons.volunteer_activism_rounded,
                            accent: tokens.primaryAccent,
                            onTap: () => _openPresetReminderFlow(
                              context: context,
                              ref: ref,
                              title: l10n.presetDailySadaqah,
                              icon: Icons.volunteer_activism_rounded,
                              accentColor: tokens.primaryAccent,
                              note: l10n.presetNoteSadaqah,
                              initialScheduleType:
                                  ReminderScheduleType.fixedTime.value,
                              initialHour: 9,
                              initialMinute: 0,
                              initialDeliveryMode:
                                  DeliveryMode.silentNotification,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                RemindersShowcase.buildCoreRemindersTarget(
                  context: context,
                  child: _buildManageSectionHeader(
                    context: context,
                    title: l10n.coreReminders,
                    subtitle: l10n.coreRemindersDesc,
                    accent: tokens.prayer,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                RemindersShowcase.buildStrongAlarmTarget(
                  context: context,
                  child: Container(
                    decoration: BoxDecoration(
                      color: tokens.cardBackgroundSoft,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                    ),
                    child: Column(
                      children: [
                        _buildCoreGroupCard(
                          context: context,
                          tokens: tokens,
                          title: l10n.prayerReminders,
                          subtitle: l10n.prayerRemindersDesc,
                          countLabel: l10n.reminderActiveCount(
                            AppTimeFormatter.localizeDigits(
                              prayerRules.length.toString(),
                              l10n.localeName,
                            ),
                          ),
                          icon: Icons.mosque_rounded,
                          accent: tokens.prayer,
                          rules: prayerRules,
                          ref: ref,
                        ),
                        Divider(
                          height: 1,
                          color: tokens.borderColor.withValues(alpha: 0.1),
                        ),
                        _buildCoreGroupCard(
                          context: context,
                          tokens: tokens,
                          title: l10n.dhikrRemindersTitle,
                          subtitle: l10n.dhikrRemindersDesc,
                          countLabel: l10n.reminderActiveCount(
                            AppTimeFormatter.localizeDigits(
                              dhikrRules.length.toString(),
                              l10n.localeName,
                            ),
                          ),
                          icon: Icons.mediation_rounded,
                          accent: tokens.dhikr,
                          rules: dhikrRules,
                          ref: ref,
                        ),
                        Divider(
                          height: 1,
                          color: tokens.borderColor.withValues(alpha: 0.1),
                        ),
                        _buildCoreGroupCard(
                          context: context,
                          tokens: tokens,
                          title: l10n.nightAmalTitle,
                          subtitle: l10n.nightAmalDesc,
                          countLabel: l10n.reminderActiveCount(
                            AppTimeFormatter.localizeDigits(
                              amalRules.length.toString(),
                              l10n.localeName,
                            ),
                          ),
                          icon: Icons.nightlight_round,
                          accent: tokens.amal,
                          rules: amalRules,
                          ref: ref,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                RemindersShowcase.buildCustomReminderTarget(
                  context: context,
                  onNext: () => _tabController.animateTo(2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildManageSectionHeader(
                        context: context,
                        title: l10n.customReminders,
                        subtitle: l10n.customRemindersDesc,
                        accent: tokens.primaryAccent,
                        trailing: FilledButton.icon(
                          onPressed: () => _openCustomReminderFlow(
                            context: context,
                            ref: ref,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: Text(l10n.createCustomReminder),
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.primaryAccent,
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.onPrimary,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            minimumSize: const Size(0, 36),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (customRules.isEmpty)
                        _buildEmptyCustomRemindersRow(context, tokens)
                      else
                        Container(
                          decoration: BoxDecoration(
                            color: tokens.cardBackgroundSoft,
                            borderRadius: BorderRadius.circular(
                              tokens.cardRadius,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: customRules.asMap().entries.map((entry) {
                              final idx = entry.key;
                              final rule = entry.value;
                              return Column(
                                children: [
                                  if (idx > 0)
                                    Divider(
                                      height: 1,
                                      color: tokens.borderColor.withValues(
                                        alpha: 0.1,
                                      ),
                                    ),
                                  _buildCustomReminderRow(
                                    context,
                                    ref,
                                    rule,
                                    tokens,
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildManageSectionHeader({
    required BuildContext context,
    required String title,
    required String subtitle,
    required Color accent,
    Widget? trailing,
  }) {
    final tokens = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 3,
          height: 18,
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: tokens.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing,
        ],
      ],
    );
  }

  Widget _buildCoreGroupCard({
    required BuildContext context,
    required AppThemeTokens tokens,
    required String title,
    required String subtitle,
    required String countLabel,
    required IconData icon,
    required Color accent,
    required List<ReminderRule> rules,
    required WidgetRef ref,
  }) {
    final l10n = AppLocalizations.of(context);
    // Label and style come from the rules themselves, so a user change (or
    // the full-screen default for prayers) shows up here.
    final groupModes = rules
        .map((rule) => deliveryModeFromValue(rule.deliveryMode))
        .toList();
    final distinctModes = <DeliveryMode>{...groupModes};
    final isSilentGroup =
        groupModes.isNotEmpty && groupModes.every((mode) => mode.isSilent);
    final deliveryLabel = distinctModes
        .map((mode) => formatReminderDeliveryLabel(l10n, mode))
        .join(' / ');

    return InkWell(
      onTap: () {
        showAppBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => CoreReminderGroupSheet(
            groupName: title,
            rules: rules,
            accentColor: accent,
          ),
        );
      },
      // Name and count on one line, then what it covers and how it rings.
      // (The count used to float over the name and a second copy of the
      // ring label squeezed the text into a narrow column.)
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            PremiumRoundIconBadge(icon: icon, accent: accent, size: 48),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(
                            tokens.pillRadius,
                          ),
                        ),
                        child: Text(
                          countLabel,
                          style: TextStyle(
                            color: accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          isSilentGroup
                              ? Icons.notifications_off_rounded
                              : Icons.notifications_active_rounded,
                          color: isSilentGroup
                              ? tokens.textMuted
                              : tokens.warningColor,
                          size: 14,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          l10n.reminderDefaultDelivery(deliveryLabel),
                          style: TextStyle(
                            color: isSilentGroup
                                ? tokens.textMuted
                                : tokens.warningColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.chevron_right_rounded,
              color: tokens.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCustomRemindersRow(
    BuildContext context,
    AppThemeTokens tokens,
  ) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.edit_notifications_rounded,
                color: tokens.textMuted,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                l10n.noCustomRemindersYet,
                style: TextStyle(
                  color: tokens.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: TextButton.icon(
              onPressed: () =>
                  _openCustomReminderFlow(context: context, ref: ref),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.addCustomReminder),
              style: TextButton.styleFrom(
                foregroundColor: tokens.primaryAccent,
                textStyle: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetupTab(BuildContext context) {
    return _buildTabList(
      children: [
        ReminderReliabilitySetupPanel(
          onPreviousTab: () => _tabController.animateTo(1),
        ),
        // Moved here from Settings (the owner, 2026-12-08); Android only.
        if (hasAndroidNativeFeatures) ...const [
          SizedBox(height: AppSpacing.lg),
          FullScreenReminderSettingsCard(),
        ],
      ],
    );
  }

  Widget _buildSectionTitle({
    required BuildContext context,
    required String title,
    required Color accent,
    bool compact = false,
    int? count,
    Widget? trailing,
  }) {
    final tokens = context.tokens;
    return Row(
      children: [
        Container(
          width: 3,
          height: compact ? 14 : 18,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  color: compact ? tokens.textSecondary : tokens.textPrimary,
                  fontSize: compact ? 14 : 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (count != null && count > 0) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(tokens.pillRadius),
                    border: Border.all(color: accent.withValues(alpha: 0.22)),
                  ),
                  child: Text(
                    AppTimeFormatter.localizeDigits(
                      count.toString(),
                      AppLocalizations.of(context).localeName,
                    ),
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing,
        ],
      ],
    );
  }

  Widget _buildEmptyInfoRow({
    required BuildContext context,
    required IconData icon,
    required String message,
    required AppThemeTokens tokens,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.lg,
        horizontal: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Icon(icon, color: tokens.textMuted, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
  }) {
    final tokens = context.tokens;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.pillRadius),
            border: Border.all(color: accent.withValues(alpha: 0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: accent, size: 17),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomReminderRow(
    BuildContext context,
    WidgetRef ref,
    ReminderRule rule,
    AppThemeTokens tokens,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final targetType = reminderTargetTypeFor(rule);
    final isPrayer = isPrayerLinkedReminder(rule);
    final isAmal =
        rule.targetType == ReminderTargetType.trackerItem.value ||
        rule.targetType == ReminderTargetType.duaEntry.value;

    final accent = isPrayer
        ? tokens.prayer
        : isAmal
        ? tokens.amal
        : tokens.settingsAccent;

    final icon = isPrayer
        ? Icons.mosque_rounded
        : isAmal
        ? Icons.checklist_rounded
        : Icons.edit_notifications_rounded;

    final nextOccurrenceAsync = ref.watch(ruleNextOccurrenceProvider(rule));

    final badgeText = formatReminderDeliveryLabelFromValue(
      l10n,
      rule.deliveryMode,
    );
    final mode = deliveryModeFromValue(rule.deliveryMode);

    final days = getRuleDaysOfWeek(rule);
    String repeatText = 'Daily';
    if (isWeeklyReminder(rule)) {
      repeatText = 'Weekly';
    } else if (days.isEmpty || days.length == 7) {
      repeatText = 'Daily';
    } else {
      repeatText = 'Custom';
    }

    return InkWell(
      onTap: () {
        showDialog<void>(
          context: context,
          barrierDismissible: true,
          builder: (_) => ReminderSheet(
            targetType: targetType,
            targetId: rule.targetId,
            title: rule.title,
            accentColor: accent,
            icon: icon,
            note: rule.note,
            categoryId: rule.categoryId,
            reminder: rule,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            PremiumRoundIconBadge(icon: icon, accent: accent, size: 40),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    getLocalizedReminderTitle(
                      context,
                      rule.titleKey,
                      rule.title,
                    ),
                    style: textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        "$repeatText • ",
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      nextOccurrenceAsync.when(
                        loading: () => const SizedBox.shrink(),
                        error: (_, _) => const SizedBox.shrink(),
                        data: (nextOccurrence) {
                          if (nextOccurrence == null) {
                            return const SizedBox.shrink();
                          }
                          final time = AppTimeFormatter.formatTimeOfDay(
                            TimeOfDay.fromDateTime(nextOccurrence),
                            Localizations.localeOf(context).languageCode,
                          );
                          return Text(
                            time,
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        switch (mode) {
                          DeliveryMode.silentNotification =>
                            Icons.notifications_off_rounded,
                          DeliveryMode.gentleBeep =>
                            Icons.notifications_active_rounded,
                          DeliveryMode.silentFullScreen =>
                            Icons.alarm_off_rounded,
                          DeliveryMode.gentleFullScreen =>
                            Icons.notification_important_rounded,
                          DeliveryMode.strongAlarm => Icons.alarm_rounded,
                        },
                        color: tokens.textMuted,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        badgeText,
                        style: TextStyle(
                          color: tokens.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: rule.isEnabled,
              activeThumbColor: tokens.primaryAccent,
              onChanged: (val) async {
                final submitController = ReminderSheetSubmitController(ref);
                await submitController.toggleEnabled(rule, val);
              },
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: tokens.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Color _getAccentColor(ReminderTargetType targetType, AppThemeTokens tokens) {
    return switch (targetType) {
      ReminderTargetType.trackerItem => tokens.amal,
      ReminderTargetType.duaEntry => tokens.dua,
      ReminderTargetType.prayer => tokens.prayer,
      ReminderTargetType.custom => tokens.settingsAccent,
    };
  }

  IconData _getIcon(ReminderTargetType targetType) {
    return switch (targetType) {
      ReminderTargetType.trackerItem => Icons.checklist_rounded,
      ReminderTargetType.duaEntry => Icons.menu_book_rounded,
      ReminderTargetType.prayer => Icons.mosque_rounded,
      ReminderTargetType.custom => Icons.notifications_none_outlined,
    };
  }

  Future<void> _openCustomReminderFlow({
    required BuildContext context,
    required WidgetRef ref,
    DeliveryMode? initialDeliveryMode,
  }) async {
    final tokens = context.tokens;
    final targetId = ref.read(idGeneratorProvider).newId();
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ReminderSheet(
        targetType: ReminderTargetType.custom,
        targetId: targetId,
        title: '',
        accentColor: tokens.settingsAccent,
        icon: Icons.notifications_none_outlined,
        initialDeliveryMode: initialDeliveryMode,
      ),
    );
  }

  /// A hub chip for a surah that is also an amal (Yasin, Waqiah, Mulk):
  /// when the user has that amal, its own reminder opens (the one it has,
  /// or a new one at its routine time), so one amal never rings twice.
  /// Otherwise a new reminder as before; [beforeSleep] starts it at the
  /// user's "before sleep" time instead of the given one.
  Future<void> _openAmalPresetReminder({
    required BuildContext context,
    required String amalKey,
    required String title,
    required IconData icon,
    required Color accentColor,
    required String note,
    bool beforeSleep = false,
    String? initialScheduleType,
    String? initialPrayerAnchor,
    int? initialOffsetMinutes,
    DeliveryMode? initialDeliveryMode,
  }) async {
    final items = await ref
        .read(trackerRepositoryProvider)
        .getItems(TrackerSection.dailyAmal);
    final item = items
        .where(
          (item) =>
              DailyAmalL10nHelper.canonicalItemTitleKey(item.title) == amalKey,
        )
        .firstOrNull;
    if (!context.mounted) return;
    if (item != null) {
      final reminder = await ref
          .read(reminderRepositoryProvider)
          .getRuleForTarget(
            targetType: ReminderTargetType.trackerItem,
            targetId: item.id,
          );
      if (!context.mounted) return;
      await showItemReminderSheet(
        context,
        item: item,
        title: DailyAmalL10nHelper.localizeItemTitle(context, item.title),
        accent: accentColor,
        reminder: reminder,
      );
      return;
    }
    final sleepStart = beforeSleep
        ? itemReminderStart(
            RoutineSlot.beforeSleep.value,
            ref.read(routineTimesForPickersProvider),
          )
        : null;
    await _openPresetReminderFlow(
      context: context,
      ref: ref,
      title: title,
      icon: icon,
      accentColor: accentColor,
      note: note,
      initialScheduleType: sleepStart?.scheduleType ?? initialScheduleType,
      initialHour: sleepStart?.hour,
      initialMinute: sleepStart?.minute,
      initialPrayerAnchor: sleepStart?.prayer ?? initialPrayerAnchor,
      initialOffsetMinutes: sleepStart?.offset ?? initialOffsetMinutes,
      initialDeliveryMode: initialDeliveryMode,
    );
  }

  Future<void> _openPresetReminderFlow({
    required BuildContext context,
    required WidgetRef ref,
    required String title,
    required IconData icon,
    required Color accentColor,
    String? note,
    String? initialScheduleType,
    int? initialHour,
    int? initialMinute,
    String? initialPrayerAnchor,
    int? initialOffsetMinutes,
    DeliveryMode? initialDeliveryMode,
  }) async {
    final targetId = ref.read(idGeneratorProvider).newId();
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ReminderSheet(
        targetType: ReminderTargetType.custom,
        targetId: targetId,
        title: title,
        note: note,
        accentColor: accentColor,
        icon: icon,
        initialScheduleType: initialScheduleType,
        initialHour: initialHour,
        initialMinute: initialMinute,
        initialPrayerAnchor: initialPrayerAnchor,
        initialOffsetMinutes: initialOffsetMinutes,
        initialDeliveryMode: initialDeliveryMode,
      ),
    );
  }
}
