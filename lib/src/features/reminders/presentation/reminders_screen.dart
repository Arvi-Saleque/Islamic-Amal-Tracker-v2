import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/presentation/prayer_times_card.dart';
import '../../../core/utils/id_generator_provider.dart';
import 'providers/reminders_providers.dart';
import 'reminder_sheet.dart';
import 'widgets/choose_reminder_target_sheet.dart';
import 'widgets/custom_reminder_composer.dart';
import 'widgets/reminders_list.dart';

// Removed custom l10n extension since flutter gen-l10n generated these keys.

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final rules = ref.watch(allRemindersProvider);
    final hasPermission = ref.watch(notificationPermissionProvider);
    final activeCount = ref.watch(activeRemindersCountProvider);
    final todayCount = ref.watch(todayRemindersCountProvider);
    final prayerLinkedCount = ref.watch(prayerLinkedRemindersCountProvider);
    final nextReminder = ref.watch(nextReminderProvider);
    final filter = ref.watch(remindersFilterProvider);

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: l10n.reminders,
        subtitle: l10n.remindersSubtitle,
        icon: Icons.notifications_rounded,
        accent: tokens.settingsAccent,
        trailing: PremiumPillButton(
          label: l10n.newReminder,
          leadingIcon: Icons.add_rounded,
          accentColor: tokens.settingsAccent,
          onPressed: () => _openNewReminderFlow(context: context, ref: ref),
        ),
      ),
      children: [
        if (!hasPermission)
          PremiumActionCard(
            title: l10n.notificationsBlocked,
            subtitle: l10n.reminderBlocked,
            icon: Icons.notifications_off_rounded,
            accent: tokens.dangerColor,
            onTap: () => ref
                .read(notificationPermissionProvider.notifier)
                .requestPermission(),
          )
        else
          PremiumInfoStrip(
            icon: Icons.notifications_active_rounded,
            accent: tokens.successColor,
            child: Text(
              l10n.notificationsReady,
              style: TextStyle(
                color: tokens.successColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

        if (rules.hasValue && ref.watch(prayerTimeSettingsProvider).hasValue)
          if ((rules.value?.any(
                    (r) =>
                        r.scheduleType ==
                            ReminderScheduleType.beforePrayer.value ||
                        r.scheduleType ==
                            ReminderScheduleType.afterPrayer.value,
                  ) ??
                  false) &&
              !(ref.watch(prayerTimeSettingsProvider).value?.hasLocation ??
                  false)) ...[
            const SizedBox(height: AppSpacing.sm),
            PremiumActionCard(
              title: l10n.prayerSettings,
              subtitle: l10n.prayerTimeWarning,
              icon: Icons.location_off_rounded,
              accent: tokens.dangerColor,
              onTap: () => showPrayerTimeSettings(context),
            ),
          ],

        const SizedBox(height: AppSpacing.lg),

        Row(
          children: [
            Expanded(
              child: _StatBox(
                title: l10n.activeReminders,
                value: '$activeCount',
                accent: tokens.settingsAccent,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatBox(
                title: l10n.scheduledToday,
                value: '$todayCount',
                accent: tokens.amal,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatBox(
                title: l10n.prayerLinked,
                value: '$prayerLinkedCount',
                accent: tokens.prayer,
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        PremiumSectionTitle(label: l10n.nextReminder),
        const SizedBox(height: AppSpacing.sm),
        if (nextReminder != null)
          _NextReminderCard(reminder: nextReminder)
        else
          PremiumCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                PremiumRoundIconBadge(
                  icon: Icons.access_time_rounded,
                  accent: tokens.textMuted,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    l10n.noNextReminder,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: AppSpacing.xl),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: l10n.allFilter,
                filter: RemindersFilter.all,
                current: filter,
              ),
              const SizedBox(width: AppSpacing.sm),
              _FilterChip(
                label: l10n.trackerFilter,
                filter: RemindersFilter.tracker,
                current: filter,
                accent: tokens.amal,
              ),
              const SizedBox(width: AppSpacing.sm),
              _FilterChip(
                label: l10n.prayerFilter,
                filter: RemindersFilter.prayer,
                current: filter,
                accent: tokens.prayer,
              ),
              const SizedBox(width: AppSpacing.sm),
              _FilterChip(
                label: l10n.duaFilter,
                filter: RemindersFilter.dua,
                current: filter,
                accent: tokens.dua,
              ),
              const SizedBox(width: AppSpacing.sm),
              _FilterChip(
                label: l10n.customFilter,
                filter: RemindersFilter.custom,
                current: filter,
                accent: tokens.primaryAccent,
              ),
              const SizedBox(width: AppSpacing.sm),
              _FilterChip(
                label: l10n.todayFilter,
                filter: RemindersFilter.today,
                current: filter,
                accent: tokens.settingsAccent,
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        rules.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.settingsAccent),
          error: (e, _) => PremiumErrorCard(
            message: '${l10n.errorLoadingReminders}: ${e.toString()}',
          ),
          data: (items) {
            final displayItems = ref.watch(filteredRemindersProvider);
            if (displayItems.isEmpty) {
              return PremiumEmptyState(
                icon: Icons.notifications_none_outlined,
                title: l10n.noRemindersYet,
                body: l10n.noRemindersDescription,
                accentColor: tokens.settingsAccent,
                action: PremiumPillButton(
                  label: l10n.newReminder,
                  leadingIcon: Icons.add_rounded,
                  accentColor: tokens.settingsAccent,
                  onPressed: () =>
                      _openNewReminderFlow(context: context, ref: ref),
                ),
              );
            }
            return RemindersList(rules: displayItems);
          },
        ),

        if (rules.asData?.value.isEmpty ?? false) ...[
          const SizedBox(height: AppSpacing.xl),
          PremiumActionCard(
            title: l10n.morningAmal,
            subtitle: l10n.reminderType,
            icon: Icons.wb_sunny_rounded,
            accent: tokens.amal,
            onTap: () => _openNewReminderFlow(
              context: context,
              ref: ref,
              initialType: ReminderTargetType.trackerItem,
              initialSearchQuery: l10n.morningAmal,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          PremiumActionCard(
            title: l10n.quranReading,
            subtitle: l10n.reminderType,
            icon: Icons.menu_book_rounded,
            accent: tokens.primaryAccent,
            onTap: () => _openNewReminderFlow(
              context: context,
              ref: ref,
              initialType: ReminderTargetType.trackerItem,
              initialSearchQuery: l10n.quranReading,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          PremiumActionCard(
            title: l10n.duaAfterMaghrib,
            subtitle: l10n.reminderType,
            icon: Icons.nightlight_round,
            accent: tokens.dua,
            onTap: () => _openNewReminderFlow(
              context: context,
              ref: ref,
              initialType: ReminderTargetType.duaEntry,
              initialSearchQuery: l10n.duaAfterMaghrib,
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.title,
    required this.value,
    required this.accent,
  });

  final String title;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.md,
        horizontal: 4,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFamily: 'HindSiliguri',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends ConsumerWidget {
  const _FilterChip({
    required this.label,
    required this.filter,
    required this.current,
    this.accent,
  });

  final String label;
  final RemindersFilter filter;
  final RemindersFilter current;
  final Color? accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final isSelected = filter == current;
    final color = accent ?? tokens.settingsAccent;

    return GestureDetector(
      onTap: () => ref.read(remindersFilterProvider.notifier).setFilter(filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : tokens.borderColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? color : tokens.textSecondary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _NextReminderCard extends StatelessWidget {
  const _NextReminderCard({required this.reminder});

  final ReminderRule reminder;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final summary = reminderSummary(context, reminder);

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      accent: tokens.settingsAccent,
      child: Row(
        children: [
          PremiumRoundIconBadge(
            icon: Icons.timer_outlined,
            accent: tokens.settingsAccent,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.title,
                  style: textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    summary,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _openNewReminderFlow({
  required BuildContext context,
  required WidgetRef ref,
  ReminderTargetType? initialType,
  String? initialSearchQuery,
}) async {
  final result = await showDialog<ChooseReminderTargetResult>(
    context: context,
    barrierDismissible: true,
    builder: (_) => ChooseReminderTargetSheet(
      initialType: initialType,
      initialSearchQuery: initialSearchQuery,
    ),
  );

  if (!context.mounted || result == null) return;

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
      ),
    );
  }
}
