import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/prayer_repository.dart';
import '../../data/prayer_gender_service.dart';
import '../../data/prayer_settings_repository.dart';
import '../../domain/prayer_gender.dart';
import '../providers/prayer_mutation_controller.dart';
import 'jumuah_controls.dart';
import 'prayer_helpers.dart';

class MockupSelectablePill<T> extends StatelessWidget {
  const MockupSelectablePill({
    required this.label,
    required this.value,
    required this.selectedValue,
    required this.onTap,
    this.activeColor,
    this.icon,
    super.key,
  });

  final String label;
  final T value;
  final T selectedValue;
  final VoidCallback onTap;
  final Color? activeColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final selected = value == selectedValue;
    final tokens = context.tokens;

    final activeBg = activeColor ?? tokens.primaryAccent;
    final activeText = tokens.textInverse;

    final inactiveBg = tokens.cardBackgroundSoft;
    final inactiveText = tokens.textSecondary;
    final borderColor = tokens.borderColor;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeBg : inactiveBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? activeBg : borderColor,
            width: 1.0,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: activeBg.withValues(alpha: 0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              Icon(icon ?? Icons.check_rounded, color: activeText, size: 13),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? activeText : inactiveText,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PillsSectionContainer extends StatelessWidget {
  const PillsSectionContainer({
    required this.title,
    required this.children,
    this.trailing,
    super.key,
  });

  final String title;
  final Widget? trailing;
  final Widget children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final containerBg = tokens.cardBackgroundSoft;
    final borderColor = tokens.borderColor.withValues(alpha: 0.3);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          children,
        ],
      ),
    );
  }
}

class ExpandedPrayerControls extends ConsumerWidget {
  const ExpandedPrayerControls({required this.log, super.key});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;

    final fardStatus = fardStatusFromValue(log.fardStatus);
    final sunnahBefore = sunnahStatusFromValue(log.sunnahBeforeStatus);
    final sunnahAfter = sunnahStatusFromValue(log.sunnahAfterStatus);
    final witr = witrStatusFromValue(log.witrStatus);

    // Harmonious curated color scheme matching the mockup using theme tokens
    final goldColor = tokens.primaryAccent;
    final greenColor = tokens.primaryAccent;
    final redColor = tokens.dangerColor;
    final greyColor = tokens.textSecondary;

    final isFriday = log.prayerDate.weekday == DateTime.friday;
    final isDhuhr = log.prayerName == 'dhuhr';
    final jumuahEnabledAsync = ref.watch(jumuahSwitchProvider);
    final jumuahEnabled = jumuahEnabledAsync.value ?? false;
    // What fits the person (gender plan, 2026-11-17).
    final gender = ref.watch(prayerGenderProvider).value;
    final split = jamaatSplitApplies(
      gender,
      ref.watch(prayerJamaatSplitProvider).value ?? false,
    );
    final marks = fardMarksFor(gender, split: split);
    final selectedMark = fardMarkOf(
      fardStatus: log.fardStatus,
      punctualityStatus: log.punctualityStatus,
      jamaatStatus: log.jamaatStatus,
      split: split,
    );
    Widget markPill(FardMark mark) {
      final statuses = fardMarkStatuses(mark, gender);
      return MockupSelectablePill<FardStatus>(
        key: ValueKey('fard-mark.${mark.name}'),
        label: switch (mark) {
          FardMark.jamaah => l10n.jamaah,
          FardMark.takbirUla => l10n.fardTakbirUla,
          FardMark.masbuq => l10n.fardMasbuq,
          FardMark.awal => l10n.awal,
          FardMark.late => l10n.late,
        },
        value: FardStatus.prayed,
        selectedValue: selectedMark == mark
            ? FardStatus.prayed
            : FardStatus.notMarked,
        activeColor: mark == FardMark.late ? goldColor : greenColor,
        onTap: () => _updateFard(
          context,
          ref,
          FardStatus.prayed,
          punctuality: statuses.punctuality,
          jamaat: statuses.jamaat,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A brother's Friday Dhuhr is always Jumu'ah (the owner,
        // 2026-12-11), so the switch is only for one who did not say.
        if (isFriday && isDhuhr && gender == null) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: tokens.cardBackgroundSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: tokens.borderColor.withValues(alpha: 0.3),
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.mosque_rounded, color: goldColor, size: 20),
                    const SizedBox(width: AppSpacing.md),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.jumuahMode,
                          style: textTheme.titleSmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.jumuahTracking,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Switch.adaptive(
                  value: jumuahEnabled,
                  onChanged: jumuahEnabledAsync.isLoading
                      ? null
                      : (enabled) => ref
                            .read(prayerMutationControllerProvider.notifier)
                            .runMutation(
                              context: context,
                              key: 'jumuah_tracking_setting',
                              action: () async {
                                await ref
                                    .read(prayerSettingsRepositoryProvider)
                                    .setJumuahTrackingEnabled(enabled);
                                await ref
                                    .read(prayerRepositoryProvider)
                                    .ensurePrayerLogsForDate(
                                      log.prayerDate,
                                      jumuahTrackingEnabled: enabled,
                                    );
                              },
                            ),
                ),
              ],
            ),
          ),
        ],
        if (log.isJumuah) ...[
          JumuahControls(log: log),
          const SizedBox(height: AppSpacing.md),
        ] else ...[
          // 1. Fard Tracking Section
          PillsSectionContainer(
            title: l10n.fard,
            children: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final mark in marks)
                      if (mark != FardMark.late) markPill(mark),
                    MockupSelectablePill<FardStatus>(
                      label: l10n.pending,
                      value: FardStatus.notMarked,
                      selectedValue: fardStatus,
                      activeColor: greyColor,
                      onTap: () =>
                          _updateFard(context, ref, FardStatus.notMarked),
                    ),
                    if (marks.contains(FardMark.late)) markPill(FardMark.late),
                    MockupSelectablePill<FardStatus>(
                      label: l10n.kaza,
                      value: FardStatus.kaza,
                      selectedValue: fardStatus,
                      activeColor: goldColor,
                      onTap: () => _updateFard(context, ref, FardStatus.kaza),
                    ),
                    MockupSelectablePill<FardStatus>(
                      label: l10n.missed,
                      value: FardStatus.missed,
                      selectedValue: fardStatus,
                      activeColor: redColor,
                      onTap: () => _updateFard(context, ref, FardStatus.missed),
                    ),
                    // A valid reason (a woman's period): left out of stats,
                    // streak, kaza and the salah lock. Not for men (gender plan).
                    if (excusedAllowedFor(gender) ||
                        fardStatus == FardStatus.excused)
                      MockupSelectablePill<FardStatus>(
                        label: l10n.excused,
                        value: FardStatus.excused,
                        selectedValue: fardStatus,
                        activeColor: greyColor,
                        onTap: () =>
                            _updateFard(context, ref, FardStatus.excused),
                      ),
                  ],
                ),
                // What the two jamaat buttons mean (decision J1).
                if (split) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.fardJamaatSplitHint,
                    key: const ValueKey('fard-split-hint'),
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // 3. Sunnah Before Segment
        if (log.sunnahBeforeRakat > 0) ...[
          PillsSectionContainer(
            title: AppTimeFormatter.localizeDigits(
              l10n.sunnahBeforeRakat(log.sunnahBeforeRakat),
              l10n.localeName,
            ),
            children: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                MockupSelectablePill<SunnahStatus>(
                  label: l10n.pending,
                  value: SunnahStatus.notMarked,
                  selectedValue: sunnahBefore,
                  activeColor: goldColor,
                  onTap: () => ref
                      .read(prayerMutationControllerProvider.notifier)
                      .runMutation(
                        context: context,
                        key: '${log.id}_sunnah_before',
                        action: () => ref
                            .read(prayerRepositoryProvider)
                            .updateSunnahBeforeStatus(
                              prayerLogId: log.id,
                              enforcePrayerPageEditWindow: true,
                              status: SunnahStatus.notMarked,
                            ),
                      ),
                ),
                MockupSelectablePill<SunnahStatus>(
                  label: l10n.prayed,
                  value: SunnahStatus.prayed,
                  selectedValue: sunnahBefore,
                  activeColor: greenColor,
                  onTap: () => ref
                      .read(prayerMutationControllerProvider.notifier)
                      .runMutation(
                        context: context,
                        key: '${log.id}_sunnah_before',
                        action: () => ref
                            .read(prayerRepositoryProvider)
                            .updateSunnahBeforeStatus(
                              prayerLogId: log.id,
                              enforcePrayerPageEditWindow: true,
                              status: SunnahStatus.prayed,
                            ),
                      ),
                ),
                MockupSelectablePill<SunnahStatus>(
                  label: l10n.missed,
                  value: SunnahStatus.missed,
                  selectedValue: sunnahBefore,
                  activeColor: redColor,
                  onTap: () => ref
                      .read(prayerMutationControllerProvider.notifier)
                      .runMutation(
                        context: context,
                        key: '${log.id}_sunnah_before',
                        action: () => ref
                            .read(prayerRepositoryProvider)
                            .updateSunnahBeforeStatus(
                              prayerLogId: log.id,
                              enforcePrayerPageEditWindow: true,
                              status: SunnahStatus.missed,
                            ),
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // 3. Sunnah After Segment
        if (log.sunnahAfterRakat > 0) ...[
          PillsSectionContainer(
            title: AppTimeFormatter.localizeDigits(
              l10n.sunnahAfterRakat(log.sunnahAfterRakat),
              l10n.localeName,
            ),
            children: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                MockupSelectablePill<SunnahStatus>(
                  label: l10n.pending,
                  value: SunnahStatus.notMarked,
                  selectedValue: sunnahAfter,
                  activeColor: goldColor,
                  onTap: () => ref
                      .read(prayerMutationControllerProvider.notifier)
                      .runMutation(
                        context: context,
                        key: '${log.id}_sunnah_after',
                        action: () => ref
                            .read(prayerRepositoryProvider)
                            .updateSunnahAfterStatus(
                              prayerLogId: log.id,
                              enforcePrayerPageEditWindow: true,
                              status: SunnahStatus.notMarked,
                            ),
                      ),
                ),
                MockupSelectablePill<SunnahStatus>(
                  label: l10n.prayed,
                  value: SunnahStatus.prayed,
                  selectedValue: sunnahAfter,
                  activeColor: greenColor,
                  onTap: () => ref
                      .read(prayerMutationControllerProvider.notifier)
                      .runMutation(
                        context: context,
                        key: '${log.id}_sunnah_after',
                        action: () => ref
                            .read(prayerRepositoryProvider)
                            .updateSunnahAfterStatus(
                              prayerLogId: log.id,
                              enforcePrayerPageEditWindow: true,
                              status: SunnahStatus.prayed,
                            ),
                      ),
                ),
                MockupSelectablePill<SunnahStatus>(
                  label: l10n.missed,
                  value: SunnahStatus.missed,
                  selectedValue: sunnahAfter,
                  activeColor: redColor,
                  onTap: () => ref
                      .read(prayerMutationControllerProvider.notifier)
                      .runMutation(
                        context: context,
                        key: '${log.id}_sunnah_after',
                        action: () => ref
                            .read(prayerRepositoryProvider)
                            .updateSunnahAfterStatus(
                              prayerLogId: log.id,
                              enforcePrayerPageEditWindow: true,
                              status: SunnahStatus.missed,
                            ),
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // 4. Witr Segment
        if (log.witrRakat > 0) ...[
          PillsSectionContainer(
            title: AppTimeFormatter.localizeDigits(
              l10n.witrRakat(log.witrRakat),
              l10n.localeName,
            ),
            children: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                MockupSelectablePill<WitrStatus>(
                  label: l10n.pending,
                  value: WitrStatus.notMarked,
                  selectedValue: witr,
                  activeColor: goldColor,
                  onTap: () => ref
                      .read(prayerMutationControllerProvider.notifier)
                      .runMutation(
                        context: context,
                        key: '${log.id}_witr',
                        action: () => ref
                            .read(prayerRepositoryProvider)
                            .updateWitrStatus(
                              prayerLogId: log.id,
                              enforcePrayerPageEditWindow: true,
                              status: WitrStatus.notMarked,
                            ),
                      ),
                ),
                MockupSelectablePill<WitrStatus>(
                  label: l10n.prayed,
                  value: WitrStatus.prayed,
                  selectedValue: witr,
                  activeColor: greenColor,
                  onTap: () => ref
                      .read(prayerMutationControllerProvider.notifier)
                      .runMutation(
                        context: context,
                        key: '${log.id}_witr',
                        action: () => ref
                            .read(prayerRepositoryProvider)
                            .updateWitrStatus(
                              prayerLogId: log.id,
                              enforcePrayerPageEditWindow: true,
                              status: WitrStatus.prayed,
                            ),
                      ),
                ),
                MockupSelectablePill<WitrStatus>(
                  label: l10n.missed,
                  value: WitrStatus.missed,
                  selectedValue: witr,
                  activeColor: redColor,
                  onTap: () => ref
                      .read(prayerMutationControllerProvider.notifier)
                      .runMutation(
                        context: context,
                        key: '${log.id}_witr',
                        action: () => ref
                            .read(prayerRepositoryProvider)
                            .updateWitrStatus(
                              prayerLogId: log.id,
                              enforcePrayerPageEditWindow: true,
                              status: WitrStatus.missed,
                            ),
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }

  Future<void> _updateFard(
    BuildContext context,
    WidgetRef ref,
    FardStatus status, {
    PunctualityStatus? punctuality,
    JamaatStatus? jamaat,
  }) {
    return ref
        .read(prayerMutationControllerProvider.notifier)
        .runMutation(
          context: context,
          key: '${log.id}_fard',
          action: () => ref
              .read(prayerRepositoryProvider)
              .updateFardStatus(
                prayerLogId: log.id,
                enforcePrayerPageEditWindow: true,
                fardStatus: status,
                punctualityStatus: punctuality,
                jamaatStatus: jamaat,
              ),
        );
  }
}
