import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_enums.dart';
import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../data/today_reminder_occurrences.dart';
import 'providers/reminders_providers.dart';
import 'reminder_sheet.dart';
import 'widgets/choose_reminder_target_sheet.dart';
import 'widgets/custom_reminder_composer.dart';

import 'controllers/reminder_sheet_submit_controller.dart';
import 'controllers/reminder_form_controller.dart';

import 'widgets/reminder_reliability_card.dart';
import 'widgets/reminder_schedule_helpers.dart';
import 'widgets/next_reminder_focus_card.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  String _prayerAmalFilter = 'All';
  bool _prayersAndAmalsExpanded = false;
  bool _customsExpanded = false;
  bool _rulesExpanded = false;
  bool _customRulesExpanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    ref.watch(reminderCategoriesBootstrapProvider);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final rulesAsync = ref.watch(allRemindersProvider);
    final todayAsync = ref.watch(todayReminderOccurrencesProvider);

    int? todayCount;
    todayAsync.whenData((data) {
      todayCount = data.upcoming.length + data.earlier.length;
    });

    int? activeCount;
    int? customCount;
    rulesAsync.whenData((data) {
      final activeRules = data.where((r) => r.deletedAt == null);
      activeCount = activeRules.where((r) => r.isEnabled).length;
      customCount = activeRules.where((r) => !r.isCore).length;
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
      child: DefaultTabController(
        length: 3,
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
                  _ReminderHubHeader(
                    todayCount: todayCount,
                    activeCount: activeCount,
                    customCount: customCount,
                    tokens: tokens,
                    isDark: isDark,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Center(
                    child: FilledButton.icon(
                      onPressed: () =>
                          _openCustomReminderFlow(context: context, ref: ref),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: Text(l10n.addCustomReminder),
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.primaryAccent,
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                          vertical: AppSpacing.md,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            tokens.pillRadius,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: tokens.cardBackgroundSoft,
                      borderRadius: BorderRadius.circular(tokens.cardRadius),
                      border: Border.all(
                        color: tokens.borderColor.withValues(alpha: 0.14),
                      ),
                    ),
                    child: TabBar(
                      labelColor: tokens.primaryAccent,
                      unselectedLabelColor: tokens.textSecondary,
                      indicatorColor: tokens.primaryAccent,
                      dividerColor: Colors.transparent,
                      tabs: [
                        Tab(text: l10n.reminderTabToday),
                        Tab(text: l10n.reminderTabReminders),
                        Tab(text: l10n.reminderTabSetup),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: TabBarView(
                children: [
                  _buildTodayTab(context, tokens),
                  _buildRemindersTab(context, tokens),
                  _buildSetupTab(context),
                ],
              ),
            ),
          ],
        ),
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
        _buildSectionTitle(
          context: context,
          title: l10n.nextReminder,
          accent: tokens.primaryAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        todayAsync.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.primaryAccent),
          error: (e, _) => PremiumErrorCard(message: e.toString()),
          data: (result) {
            final hasUpcoming = result.upcoming.isNotEmpty;

            if (!hasUpcoming) {
              return PremiumEmptyState(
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
              );
            }

            final nextOccurrence = hasUpcoming ? result.upcoming.first : null;
            final upcomingTimeline = hasUpcoming
                ? result.upcoming.skip(1).toList()
                : <TodayReminderOccurrence>[];

            final upcomingPrayersAndAmals = upcomingTimeline
                .where(
                  (occ) =>
                      occ.rule.isCore ||
                      occ.rule.id.startsWith('core_') ||
                      occ.rule.targetType == ReminderTargetType.prayer.value ||
                      occ.rule.targetType ==
                          ReminderTargetType.trackerItem.value ||
                      occ.rule.targetType == ReminderTargetType.duaEntry.value,
                )
                .toList();
            final upcomingCustoms = upcomingTimeline
                .where(
                  (occ) =>
                      !occ.rule.isCore &&
                      !occ.rule.id.startsWith('core_') &&
                      occ.rule.targetType == ReminderTargetType.custom.value,
                )
                .toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NextReminderFocusCard(occurrence: nextOccurrence),
                const SizedBox(height: AppSpacing.lg),
                if (result.hasUnresolvedPrayerRelativeReminders) ...[
                  _buildPrayerLocationWarning(context, tokens),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (upcomingPrayersAndAmals.isEmpty &&
                    upcomingCustoms.isEmpty) ...[
                  _buildSectionTitle(
                    context: context,
                    title: l10n.reminderUpcomingSectionTitle,
                    accent: tokens.amal,
                    compact: true,
                    count: 0,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _buildTodayOccurrences(
                    context,
                    upcomingTimeline,
                    tokens,
                    emptyMessage: l10n.reminderNoUpcomingToday,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ] else ...[
                  if (upcomingPrayersAndAmals.isNotEmpty) ...[
                    _buildCollapsibleSectionTitle(
                      context: context,
                      title: l10n.upcomingPrayersAndAmalsTitle,
                      accent: tokens.prayer,
                      compact: true,
                      count: upcomingPrayersAndAmals.length,
                      isExpanded: _prayersAndAmalsExpanded,
                      onTap: () => setState(
                        () => _prayersAndAmalsExpanded =
                            !_prayersAndAmalsExpanded,
                      ),
                    ),
                    AnimatedCrossFade(
                      firstChild: const SizedBox.shrink(),
                      secondChild: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: _buildTodayOccurrences(
                          context,
                          upcomingPrayersAndAmals,
                          tokens,
                          emptyMessage: '',
                        ),
                      ),
                      crossFadeState: _prayersAndAmalsExpanded
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 200),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (upcomingCustoms.isNotEmpty) ...[
                    _buildCollapsibleSectionTitle(
                      context: context,
                      title: l10n.upcomingCustomRemindersTitle,
                      accent: tokens.settingsAccent,
                      compact: true,
                      count: upcomingCustoms.length,
                      isExpanded: _customsExpanded,
                      onTap: () =>
                          setState(() => _customsExpanded = !_customsExpanded),
                    ),
                    AnimatedCrossFade(
                      firstChild: const SizedBox.shrink(),
                      secondChild: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: _buildTodayOccurrences(
                          context,
                          upcomingCustoms,
                          tokens,
                          emptyMessage: '',
                        ),
                      ),
                      crossFadeState: _customsExpanded
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 200),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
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
        final time = TimeOfDay.fromDateTime(occ.triggerAt).format(context);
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
        final double opacity = earlier && !isMissed ? 0.72 : 1.0;

        final borderAccent = isMissed
            ? tokens.warningColor.withValues(alpha: 0.3)
            : tokens.borderColor.withValues(alpha: 0.12);

        final cardBg = earlier && !isMissed
            ? tokens.cardBackgroundSoft.withValues(alpha: 0.7)
            : tokens.cardBackgroundSoft;

        return Opacity(
          opacity: opacity,
          child: Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              border: Border.all(color: borderAccent),
              boxShadow: isMissed
                  ? [
                      BoxShadow(
                        color: tokens.warningColor.withValues(
                          alpha: isDark ? 0.08 : 0.04,
                        ),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(tokens.cardRadius - 1),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 4,
                    child: Container(
                      color: isMissed ? tokens.warningColor : accent,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PremiumRoundIconBadge(
                          icon: _getIcon(targetType),
                          accent: accent,
                          size: 40,
                          iconSize: 20,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: tokens.textPrimary,
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          time,
                                          style: TextStyle(
                                            color: tokens.textPrimary,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  _buildRightSideChip(
                                    context: context,
                                    occ: occ,
                                    tokens: tokens,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                relative,
                                style: TextStyle(
                                  color: earlier
                                      ? (isMissed
                                            ? tokens.warningColor
                                            : tokens.textSecondary)
                                      : accent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                earlier
                                    ? '$definition • $delivery'
                                    : definition,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: tokens.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRightSideChip({
    required BuildContext context,
    required TodayReminderOccurrence occ,
    required AppThemeTokens tokens,
  }) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (occ.status == TodayReminderStatus.missed) {
      final color = tokens.warningColor;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.15 : 0.08),
          borderRadius: BorderRadius.circular(tokens.pillRadius),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Text(
          l10n.reminderStatusMissed,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    if (occ.status != TodayReminderStatus.upcoming) {
      final statusLabel = formatTodayReminderStatus(l10n, occ.status);
      final Color color = switch (occ.status) {
        TodayReminderStatus.completed => tokens.successColor,
        TodayReminderStatus.dismissed ||
        TodayReminderStatus.snoozed ||
        TodayReminderStatus.triggered => tokens.infoColor,
        _ => tokens.textSecondary,
      };

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.15 : 0.08),
          borderRadius: BorderRadius.circular(tokens.pillRadius),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Text(
          statusLabel,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    final deliveryText = formatReminderDeliveryLabel(l10n, occ.deliveryMode);
    final Color badgeColor = switch (occ.deliveryMode) {
      DeliveryMode.silentNotification => tokens.textSecondary,
      DeliveryMode.gentleBeep => tokens.warningColor,
      DeliveryMode.strongAlarm => tokens.dangerColor,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(color: badgeColor.withValues(alpha: 0.25)),
      ),
      child: Text(
        deliveryText,
        style: TextStyle(
          color: badgeColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildRemindersTab(BuildContext context, AppThemeTokens tokens) {
    final l10n = AppLocalizations.of(context);
    final rulesAsync = ref.watch(allRemindersProvider);

    return _buildTabList(
      children: [
        Text(
          l10n.remindersQuickCreateTitle,
          style: TextStyle(
            color: tokens.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _buildQuickActionChip(
              context: context,
              label: l10n.reminderQuickActionPrayer,
              icon: Icons.mosque_rounded,
              accent: tokens.prayer,
              onTap: () => _openNewReminderFlow(
                context: context,
                ref: ref,
                initialType: ReminderTargetType.prayer,
                initialScheduleType: 'before_prayer_start',
              ),
            ),
            _buildQuickActionChip(
              context: context,
              label: l10n.reminderQuickActionDaily,
              icon: Icons.schedule_rounded,
              accent: tokens.amal,
              onTap: () => _openNewReminderFlow(
                context: context,
                ref: ref,
                initialScheduleType: 'fixed_time',
                initialWeekdays: const [],
              ),
            ),
            _buildQuickActionChip(
              context: context,
              label: l10n.reminderQuickActionWeekly,
              icon: Icons.calendar_month_rounded,
              accent: tokens.dua,
              onTap: () => _openNewReminderFlow(
                context: context,
                ref: ref,
                initialScheduleType: 'fixed_time',
                initialWeekdays: [DateTime.friday],
              ),
            ),
            _buildQuickActionChip(
              context: context,
              label: l10n.reminderQuickActionCustom,
              icon: Icons.edit_notifications_rounded,
              accent: tokens.settingsAccent,
              onTap: () => _openCustomReminderFlow(context: context, ref: ref),
            ),
            _buildQuickActionChip(
              context: context,
              label: l10n.reminderQuickActionStrongAlarm,
              icon: Icons.alarm_rounded,
              accent: tokens.dangerColor,
              onTap: () => _openCustomReminderFlow(
                context: context,
                ref: ref,
                initialDeliveryMode: DeliveryMode.strongAlarm,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        rulesAsync.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.primaryAccent),
          error: (e, _) => PremiumErrorCard(message: e.toString()),
          data: (allRules) {
            final activeRules = allRules
                .where((r) => r.deletedAt == null)
                .toList();

            final coreRules = activeRules.where((r) => r.isCore).toList();
            final coreOrder = [
              'core_prayer_fajr',
              'core_prayer_dhuhr',
              'core_prayer_asr',
              'core_prayer_maghrib',
              'core_prayer_isha',
              'core_azkar_morning',
              'core_azkar_evening',
              'core_night_amal',
            ];
            coreRules.sort((a, b) {
              final idxA = coreOrder.indexOf(a.id);
              final idxB = coreOrder.indexOf(b.id);
              return idxA.compareTo(idxB);
            });

            final filteredCoreRules = coreRules.where((rule) {
              if (_prayerAmalFilter == 'Prayer') {
                return rule.targetType == ReminderTargetType.prayer.value;
              } else if (_prayerAmalFilter == 'Amal') {
                return rule.targetType != ReminderTargetType.prayer.value;
              }
              return true;
            }).toList();

            final customRules = activeRules.where((r) => !r.isCore).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCollapsibleReminderSectionHeader(
                  context: context,
                  title: l10n.prayerAndAmalRemindersTitle,
                  subtitle: l10n.prayerAndAmalRemindersSubtitle,
                  accent: tokens.prayer,
                  isExpanded: _rulesExpanded,
                  onTap: () => setState(() => _rulesExpanded = !_rulesExpanded),
                ),
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.xs),
                      _buildFilterChips(context, tokens),
                      const SizedBox(height: AppSpacing.xs),
                      ...filteredCoreRules.map(
                        (rule) =>
                            _buildFixedReminderRow(context, ref, rule, tokens),
                      ),
                    ],
                  ),
                  crossFadeState: _rulesExpanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 200),
                ),
                const SizedBox(height: AppSpacing.xl),
                _buildCollapsibleReminderSectionHeader(
                  context: context,
                  title: l10n.customRemindersTitle,
                  subtitle: l10n.customRemindersSubtitle,
                  accent: tokens.settingsAccent,
                  count: customRules.length,
                  isExpanded: _customRulesExpanded,
                  onTap: () => setState(
                    () => _customRulesExpanded = !_customRulesExpanded,
                  ),
                ),
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: customRules.isEmpty
                        ? _buildEmptyCustomRemindersRow(context, tokens)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: customRules
                                .map(
                                  (rule) => _buildCustomReminderRow(
                                    context,
                                    ref,
                                    rule,
                                    tokens,
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                  crossFadeState: _customRulesExpanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 200),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildReminderSectionHeader({
    required BuildContext context,
    required String title,
    required String subtitle,
    required Color accent,
    int? count,
  }) {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 3,
              height: 18,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              title,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 16,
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
                  count.toString(),
                  style: TextStyle(
                    color: accent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 12.0),
          child: Text(
            subtitle,
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCollapsibleReminderSectionHeader({
    required BuildContext context,
    required String title,
    required String subtitle,
    required Color accent,
    required bool isExpanded,
    required VoidCallback onTap,
    int? count,
  }) {
    final tokens = context.tokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 18,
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
                          color: tokens.textPrimary,
                          fontSize: 16,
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
                            borderRadius: BorderRadius.circular(
                              tokens.pillRadius,
                            ),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Text(
                            count.toString(),
                            style: TextStyle(
                              color: accent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  isExpanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: tokens.textSecondary,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 12.0),
              child: Text(
                subtitle,
                style: TextStyle(
                  color: tokens.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context, AppThemeTokens tokens) {
    final filters = ['All', 'Prayer', 'Amal'];
    return Padding(
      padding: const EdgeInsets.only(
        left: 12.0,
        top: AppSpacing.sm,
        bottom: AppSpacing.xs,
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        children: filters.map((f) {
          final isSelected = _prayerAmalFilter == f;
          final Color chipColor = isSelected
              ? tokens.primaryAccent
              : tokens.cardBackground;
          final Color textColor = isSelected
              ? Theme.of(context).colorScheme.onPrimary
              : tokens.textSecondary;
          final Color borderColor = isSelected
              ? tokens.primaryAccent
              : tokens.borderColor.withValues(alpha: 0.15);

          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                setState(() {
                  _prayerAmalFilter = f;
                });
              },
              borderRadius: BorderRadius.circular(tokens.pillRadius),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: chipColor,
                  borderRadius: BorderRadius.circular(tokens.pillRadius),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  f,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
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

  Widget _buildCompactChip({
    required String label,
    required Color color,
    required bool isDark,
    required AppThemeTokens tokens,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSetupTab(BuildContext context) {
    return _buildTabList(children: const [ReminderReliabilitySetupPanel()]);
  }

  Widget _buildSectionTitle({
    required BuildContext context,
    required String title,
    required Color accent,
    bool compact = false,
    int? count,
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
                    count.toString(),
                    style: TextStyle(
                      color: accent,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCollapsibleSectionTitle({
    required BuildContext context,
    required String title,
    required Color accent,
    required bool isExpanded,
    required VoidCallback onTap,
    bool compact = false,
    int? count,
  }) {
    final tokens = context.tokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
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
                      color: compact
                          ? tokens.textSecondary
                          : tokens.textPrimary,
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
                        border: Border.all(
                          color: accent.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Text(
                        count.toString(),
                        style: TextStyle(
                          color: accent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              isExpanded
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
              color: tokens.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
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

  Widget _buildFixedReminderRow(
    BuildContext context,
    WidgetRef ref,
    ReminderRule rule,
    AppThemeTokens tokens,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final targetType = reminderTargetTypeFor(rule);
    final isPrayer = rule.targetType == ReminderTargetType.prayer.value;
    final accent = isPrayer ? tokens.prayer : tokens.amal;
    final icon = isPrayer ? Icons.mosque_rounded : Icons.checklist_rounded;
    final ruleDefinition = formatReminderRuleDefinitionSummary(context, rule);
    final nextOccurrenceAsync = ref.watch(ruleNextOccurrenceProvider(rule));

    final badgeText = formatReminderDeliveryLabelFromValue(
      l10n,
      rule.deliveryMode,
    );
    final badgeColor = switch (rule.deliveryMode) {
      'silent_notification' => tokens.textSecondary,
      'strong_alarm' => tokens.dangerColor,
      _ => tokens.primaryAccent,
    };

    final categoryText = isPrayer ? 'Prayer' : 'Amal';
    final categoryColor = isPrayer ? tokens.prayer : tokens.amal;

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.15)),
      ),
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
                    getLocalizedCoreReminderTitle(
                      context,
                      rule.titleKey,
                      rule.title,
                    ),
                    style: textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  nextOccurrenceAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (nextOccurrence) {
                      if (nextOccurrence == null) {
                        return const SizedBox.shrink();
                      }
                      final time = TimeOfDay.fromDateTime(
                        nextOccurrence,
                      ).format(context);
                      final remaining = formatReminderRelativeTime(
                        l10n,
                        nextOccurrence.difference(DateTime.now()),
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          l10n.reminderNextSummary(time, remaining),
                          style: textTheme.bodySmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      );
                    },
                  ),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        ruleDefinition,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 4),
                      _buildCompactChip(
                        label: categoryText,
                        color: categoryColor,
                        isDark: isDark,
                        tokens: tokens,
                      ),
                      _buildCompactChip(
                        label: badgeText,
                        color: badgeColor,
                        isDark: isDark,
                        tokens: tokens,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.edit_outlined,
                color: tokens.textMuted,
                size: 20,
              ),
              onPressed: () {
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
            ),
          ],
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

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

    final ruleDefinition = formatReminderRuleDefinitionSummary(context, rule);
    final nextOccurrenceAsync = ref.watch(ruleNextOccurrenceProvider(rule));

    final badgeText = formatReminderDeliveryLabelFromValue(
      l10n,
      rule.deliveryMode,
    );
    final badgeColor = switch (rule.deliveryMode) {
      'silent_notification' => tokens.textSecondary,
      'strong_alarm' => tokens.dangerColor,
      _ => tokens.primaryAccent,
    };

    // Category Label
    final categoryText = isPrayer
        ? 'Prayer'
        : isAmal
        ? 'Amal'
        : 'Custom';
    final categoryColor = isPrayer
        ? tokens.prayer
        : isAmal
        ? tokens.amal
        : tokens.settingsAccent;

    // Repeat pattern label
    final days = getRuleDaysOfWeek(rule);
    String repeatText = 'Daily';
    if (isWeeklyReminder(rule)) {
      repeatText = 'Weekly';
    } else if (days.isEmpty || days.length == 7) {
      repeatText = 'Daily';
    } else {
      repeatText = 'Custom';
    }
    final repeatColor = repeatText == 'Weekly'
        ? tokens.dua
        : repeatText == 'Daily'
        ? tokens.amal
        : tokens.settingsAccent;

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.15)),
      ),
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
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  if (rule.note != null && rule.note!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      rule.note!,
                      style: TextStyle(
                        color: tokens.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  nextOccurrenceAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (nextOccurrence) {
                      if (nextOccurrence == null) {
                        return const SizedBox.shrink();
                      }
                      final time = TimeOfDay.fromDateTime(
                        nextOccurrence,
                      ).format(context);
                      final remaining = formatReminderRelativeTime(
                        l10n,
                        nextOccurrence.difference(DateTime.now()),
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          l10n.reminderNextSummary(time, remaining),
                          style: textTheme.bodySmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      );
                    },
                  ),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        ruleDefinition,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 4),
                      _buildCompactChip(
                        label: categoryText,
                        color: categoryColor,
                        isDark: isDark,
                        tokens: tokens,
                      ),
                      _buildCompactChip(
                        label: repeatText,
                        color: repeatColor,
                        isDark: isDark,
                        tokens: tokens,
                      ),
                      _buildCompactChip(
                        label: badgeText,
                        color: badgeColor,
                        isDark: isDark,
                        tokens: tokens,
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
                if (val) {
                  final formState = ReminderFormController(
                    reminder: rule,
                  ).value;
                  await submitController.save(
                    form: formState,
                    targetType: targetType,
                    targetId: rule.targetId,
                    title: rule.title,
                    note: rule.note,
                    categoryId: rule.categoryId,
                  );
                } else {
                  await submitController.disable(
                    reminder: rule,
                    targetType: targetType,
                    targetId: rule.targetId,
                  );
                }
              },
            ),
            IconButton(
              icon: Icon(
                Icons.edit_outlined,
                color: tokens.textMuted,
                size: 20,
              ),
              onPressed: () {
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
            ),
            IconButton(
              icon: Icon(
                Icons.delete_outline_rounded,
                color: tokens.dangerColor.withValues(alpha: 0.8),
                size: 20,
              ),
              onPressed: () => _confirmDelete(context, ref, rule),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, ReminderRule rule) {
    final l10n = AppLocalizations.of(context);
    final targetType = reminderTargetTypeFor(rule);
    showDialog<void>(
      context: context,
      builder: (context) {
        final tokens = context.tokens;
        return AlertDialog(
          backgroundColor: tokens.pageBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.panelRadius),
          ),
          title: Text(
            l10n.deleteReminder,
            style: TextStyle(color: tokens.textPrimary),
          ),
          content: Text(
            l10n.deleteReminderConfirm,
            style: TextStyle(color: tokens.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                l10n.cancel,
                style: TextStyle(color: tokens.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await ReminderSheetSubmitController(ref).disable(
                  reminder: rule,
                  targetType: targetType,
                  targetId: rule.targetId,
                );
              },
              child: Text(
                l10n.delete,
                style: TextStyle(
                  color: tokens.dangerColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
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

  Future<void> _openNewReminderFlow({
    required BuildContext context,
    required WidgetRef ref,
    ReminderTargetType? initialType,
    String? initialSearchQuery,
    String? initialScheduleType,
    List<int>? initialWeekdays,
  }) async {
    final result = await showDialog<ChooseReminderTargetResult>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ChooseReminderTargetSheet(
        initialType: initialType,
        initialSearchQuery: initialSearchQuery,
        initialScheduleType: initialScheduleType,
        initialWeekdays: initialWeekdays,
      ),
    );

    if (result == null) return;
    if (!context.mounted) return;

    if (result.presetSavedDirectly) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.reminderSavedSuccess),
          backgroundColor: context.tokens.settingsAccent,
        ),
      );
      return;
    }

    if (result.targetType == null && !result.openComposer) return;

    if (result.openComposer) {
      final composerResult = await showDialog<CustomReminderComposerResult>(
        context: context,
        barrierDismissible: true,
        builder: (_) => const CustomReminderComposer(),
      );

      if (!context.mounted || composerResult == null) return;

      final targetId = ref.read(idGeneratorProvider).newId();
      showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (_) => ReminderSheet(
          targetType: ReminderTargetType.custom,
          targetId: targetId,
          title: composerResult.title,
          accentColor: composerResult.accentColor,
          icon: composerResult.icon,
          note: composerResult.note,
          categoryId: composerResult.categoryId,
          initialScheduleType: initialScheduleType,
          initialWeekdays: initialWeekdays,
        ),
      );
    } else {
      showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (_) => ReminderSheet(
          targetType: result.targetType!,
          targetId: result.targetId!,
          title: result.title!,
          accentColor: result.accentColor!,
          icon: result.icon!,
          note: result.note,
          categoryId: result.categoryId,
          initialScheduleType:
              result.initialScheduleType ?? initialScheduleType,
          initialHour: result.initialHour,
          initialMinute: result.initialMinute,
          initialPrayerAnchor: result.initialPrayerAnchor,
          initialOffsetMinutes: result.initialOffsetMinutes,
          initialWeekdays: result.initialWeekdays ?? initialWeekdays,
        ),
      );
    }
  }
}

class _ReminderHubHeader extends StatelessWidget {
  const _ReminderHubHeader({
    required this.todayCount,
    required this.activeCount,
    required this.customCount,
    required this.tokens,
    required this.isDark,
  });

  final int? todayCount;
  final int? activeCount;
  final int? customCount;
  final AppThemeTokens tokens;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        border: Border.all(
          color: tokens.primaryAccent.withValues(alpha: 0.12),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.08 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            PremiumRoundIconBadge(
              icon: Icons.notifications_active_rounded,
              accent: tokens.primaryAccent,
              size: 56,
              iconSize: 26,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.reminderHubTitle,
                    style: textTheme.headlineSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    "Organize prayers, Amal reminders, alarms, and custom alerts.",
                    style: textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                  if (todayCount != null ||
                      activeCount != null ||
                      customCount != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (todayCount != null)
                          _ReminderHeaderStatChip(
                            label: "${l10n.reminderTabToday} $todayCount",
                            color: tokens.prayer,
                            tokens: tokens,
                            isDark: isDark,
                          ),
                        if (activeCount != null)
                          _ReminderHeaderStatChip(
                            label: "Active $activeCount",
                            color: tokens.amal,
                            tokens: tokens,
                            isDark: isDark,
                          ),
                        if (customCount != null)
                          _ReminderHeaderStatChip(
                            label: "Custom $customCount",
                            color: tokens.settingsAccent,
                            tokens: tokens,
                            isDark: isDark,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderHeaderStatChip extends StatelessWidget {
  const _ReminderHeaderStatChip({
    required this.label,
    required this.color,
    required this.tokens,
    required this.isDark,
  });

  final String label;
  final Color color;
  final AppThemeTokens tokens;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(color: color.withValues(alpha: 0.22), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
