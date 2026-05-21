import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/prayer_repository.dart';
import 'jumuah_controls.dart';
import 'prayer_helpers.dart';
import 'prayer_note_card.dart';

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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final activeBg = activeColor ?? (isDark ? tokens.primaryAccent : const Color(0xFF1E3A2F));
    final activeText = Colors.white;

    final inactiveBg = isDark ? tokens.cardBackgroundSoft : Colors.white;
    final inactiveText = isDark ? tokens.textSecondary : const Color(0xFF4A4A4A);
    final borderColor = isDark ? tokens.borderColor : const Color(0xFFE5E5E5);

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
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              Icon(
                icon ?? Icons.check_rounded,
                color: activeText,
                size: 13,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? activeText : inactiveText,
                fontWeight: FontWeight.w600,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    final containerBg = isDark ? tokens.cardBackground : Colors.white;
    final borderColor = isDark ? tokens.borderColor : const Color(0xFFF3EAD1).withValues(alpha: 0.4);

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
              Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  color: isDark ? tokens.textPrimary : const Color(0xFF1E3A2F),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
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
    if (log.isJumuah) {
      return JumuahControls(log: log);
    }

    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final fardStatus = fardStatusFromValue(log.fardStatus);
    final punctualityStatus = punctualityStatusFromValue(log.punctualityStatus);
    final jamaatStatus = jamaatStatusFromValue(log.jamaatStatus);
    final sunnahBefore = sunnahStatusFromValue(log.sunnahBeforeStatus);
    final sunnahAfter = sunnahStatusFromValue(log.sunnahAfterStatus);
    final witr = witrStatusFromValue(log.witrStatus);

    final isFardPrayed = fardStatus == FardStatus.prayed;

    // Harmonious curated color scheme matching the mockup
    final goldColor = isDark ? tokens.primaryAccent : const Color(0xFFDCA100);
    final greenColor = isDark ? const Color(0xFF5E8B75) : const Color(0xFF1E3A2F);
    final redColor = isDark ? tokens.dangerColor : const Color(0xFFD35400);
    final greyColor = isDark ? tokens.textSecondary : const Color(0xFF7F8C8D);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Fard Tracking Section
        PillsSectionContainer(
          title: l10n.fard,
          trailing: GestureDetector(
            onTap: () => showPrayerNoteSheet(context, ref, log),
            child: Icon(
              Icons.edit_note_outlined,
              color: goldColor,
              size: 22,
            ),
          ),
          children: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              MockupSelectablePill<FardStatus>(
                label: l10n.onTime,
                value: FardStatus.prayed,
                selectedValue: isFardPrayed && punctualityStatus == PunctualityStatus.onTime ? FardStatus.prayed : FardStatus.notMarked,
                activeColor: greenColor,
                onTap: () => _updateFard(
                  ref,
                  FardStatus.prayed,
                  punctuality: PunctualityStatus.onTime,
                  jamaat: jamaatStatus == JamaatStatus.notApplicable
                      ? JamaatStatus.congregation
                      : jamaatStatus,
                ),
              ),
              MockupSelectablePill<FardStatus>(
                label: l10n.pending,
                value: FardStatus.notMarked,
                selectedValue: fardStatus,
                activeColor: greyColor,
                onTap: () => _updateFard(ref, FardStatus.notMarked),
              ),
              MockupSelectablePill<FardStatus>(
                label: l10n.late,
                value: FardStatus.prayed,
                selectedValue: isFardPrayed && punctualityStatus == PunctualityStatus.lateWithinTime ? FardStatus.prayed : FardStatus.notMarked,
                activeColor: goldColor,
                onTap: () => _updateFard(
                  ref,
                  FardStatus.prayed,
                  punctuality: PunctualityStatus.lateWithinTime,
                  jamaat: jamaatStatus == JamaatStatus.notApplicable
                      ? JamaatStatus.alone
                      : jamaatStatus,
                ),
              ),
              MockupSelectablePill<FardStatus>(
                label: l10n.kaza,
                value: FardStatus.kaza,
                selectedValue: fardStatus,
                activeColor: goldColor,
                onTap: () => _updateFard(ref, FardStatus.kaza),
              ),
              MockupSelectablePill<FardStatus>(
                label: l10n.missed,
                value: FardStatus.missed,
                selectedValue: fardStatus,
                activeColor: redColor,
                onTap: () => _updateFard(ref, FardStatus.missed),
              ),
              MockupSelectablePill<FardStatus>(
                label: l10n.excused,
                value: FardStatus.excused,
                selectedValue: fardStatus,
                activeColor: greyColor,
                onTap: () => _updateFard(ref, FardStatus.excused),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 2. Dual columns for Congregation and Sunnah Before (if sunnah before exists)
        if (isFardPrayed && log.sunnahBeforeRakat > 0) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: PillsSectionContainer(
                  title: l10n.congregation,
                  children: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      MockupSelectablePill<JamaatStatus>(
                        label: l10n.congregation,
                        value: JamaatStatus.congregation,
                        selectedValue: jamaatStatus == JamaatStatus.notApplicable
                            ? JamaatStatus.congregation
                            : jamaatStatus,
                        activeColor: greenColor,
                        onTap: () => _updateFard(
                          ref,
                          FardStatus.prayed,
                          punctuality: punctualityStatus == PunctualityStatus.notApplicable
                              ? PunctualityStatus.onTime
                              : punctualityStatus,
                          jamaat: JamaatStatus.congregation,
                        ),
                      ),
                      MockupSelectablePill<JamaatStatus>(
                        label: l10n.alone,
                        value: JamaatStatus.alone,
                        selectedValue: jamaatStatus == JamaatStatus.notApplicable
                            ? JamaatStatus.alone
                            : jamaatStatus,
                        activeColor: greenColor,
                        onTap: () => _updateFard(
                          ref,
                          FardStatus.prayed,
                          punctuality: punctualityStatus == PunctualityStatus.notApplicable
                              ? PunctualityStatus.onTime
                              : punctualityStatus,
                          jamaat: JamaatStatus.alone,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: PillsSectionContainer(
                  title: l10n.sunnahBeforeRakat(log.sunnahBeforeRakat),
                  children: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      MockupSelectablePill<SunnahStatus>(
                        label: l10n.prayed,
                        value: SunnahStatus.prayed,
                        selectedValue: sunnahBefore,
                        activeColor: greenColor,
                        onTap: () => ref
                            .read(prayerRepositoryProvider)
                            .updateSunnahBeforeStatus(
                              prayerLogId: log.id,
                              status: SunnahStatus.prayed,
                            ),
                      ),
                      MockupSelectablePill<SunnahStatus>(
                        label: l10n.missed,
                        value: SunnahStatus.missed,
                        selectedValue: sunnahBefore,
                        activeColor: redColor,
                        onTap: () => ref
                            .read(prayerRepositoryProvider)
                            .updateSunnahBeforeStatus(
                              prayerLogId: log.id,
                              status: SunnahStatus.missed,
                            ),
                      ),
                      MockupSelectablePill<SunnahStatus>(
                        label: l10n.pending,
                        value: SunnahStatus.notMarked,
                        selectedValue: sunnahBefore,
                        activeColor: goldColor,
                        onTap: () => ref
                            .read(prayerRepositoryProvider)
                            .updateSunnahBeforeStatus(
                              prayerLogId: log.id,
                              status: SunnahStatus.notMarked,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ] else ...[
          if (isFardPrayed) ...[
            PillsSectionContainer(
              title: l10n.congregation,
              children: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  MockupSelectablePill<JamaatStatus>(
                    label: l10n.congregation,
                    value: JamaatStatus.congregation,
                    selectedValue: jamaatStatus == JamaatStatus.notApplicable
                        ? JamaatStatus.congregation
                        : jamaatStatus,
                    activeColor: greenColor,
                    onTap: () => _updateFard(
                      ref,
                      FardStatus.prayed,
                      punctuality: punctualityStatus == PunctualityStatus.notApplicable
                          ? PunctualityStatus.onTime
                          : punctualityStatus,
                      jamaat: JamaatStatus.congregation,
                    ),
                  ),
                  MockupSelectablePill<JamaatStatus>(
                    label: l10n.alone,
                    value: JamaatStatus.alone,
                    selectedValue: jamaatStatus == JamaatStatus.notApplicable
                        ? JamaatStatus.alone
                        : jamaatStatus,
                    activeColor: greenColor,
                    onTap: () => _updateFard(
                      ref,
                      FardStatus.prayed,
                      punctuality: punctualityStatus == PunctualityStatus.notApplicable
                          ? PunctualityStatus.onTime
                          : punctualityStatus,
                      jamaat: JamaatStatus.alone,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (log.sunnahBeforeRakat > 0) ...[
            PillsSectionContainer(
              title: l10n.sunnahBeforeRakat(log.sunnahBeforeRakat),
              children: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  MockupSelectablePill<SunnahStatus>(
                    label: l10n.prayed,
                    value: SunnahStatus.prayed,
                    selectedValue: sunnahBefore,
                    activeColor: greenColor,
                    onTap: () => ref
                        .read(prayerRepositoryProvider)
                        .updateSunnahBeforeStatus(
                          prayerLogId: log.id,
                          status: SunnahStatus.prayed,
                        ),
                  ),
                  MockupSelectablePill<SunnahStatus>(
                    label: l10n.missed,
                    value: SunnahStatus.missed,
                    selectedValue: sunnahBefore,
                    activeColor: redColor,
                    onTap: () => ref
                        .read(prayerRepositoryProvider)
                        .updateSunnahBeforeStatus(
                          prayerLogId: log.id,
                          status: SunnahStatus.missed,
                        ),
                  ),
                  MockupSelectablePill<SunnahStatus>(
                    label: l10n.pending,
                    value: SunnahStatus.notMarked,
                    selectedValue: sunnahBefore,
                    activeColor: goldColor,
                    onTap: () => ref
                        .read(prayerRepositoryProvider)
                        .updateSunnahBeforeStatus(
                          prayerLogId: log.id,
                          status: SunnahStatus.notMarked,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],

        // 3. Sunnah After Segment
        if (log.sunnahAfterRakat > 0) ...[
          PillsSectionContainer(
            title: l10n.sunnahAfterRakat(log.sunnahAfterRakat),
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
                      .read(prayerRepositoryProvider)
                      .updateSunnahAfterStatus(
                        prayerLogId: log.id,
                        status: SunnahStatus.notMarked,
                      ),
                ),
                MockupSelectablePill<SunnahStatus>(
                  label: l10n.prayed,
                  value: SunnahStatus.prayed,
                  selectedValue: sunnahAfter,
                  activeColor: greenColor,
                  onTap: () => ref
                      .read(prayerRepositoryProvider)
                      .updateSunnahAfterStatus(
                        prayerLogId: log.id,
                        status: SunnahStatus.prayed,
                      ),
                ),
                MockupSelectablePill<SunnahStatus>(
                  label: l10n.missed,
                  value: SunnahStatus.missed,
                  selectedValue: sunnahAfter,
                  activeColor: redColor,
                  onTap: () => ref
                      .read(prayerRepositoryProvider)
                      .updateSunnahAfterStatus(
                        prayerLogId: log.id,
                        status: SunnahStatus.missed,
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
            title: l10n.witrRakat(log.witrRakat),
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
                      .read(prayerRepositoryProvider)
                      .updateWitrStatus(
                        prayerLogId: log.id,
                        status: WitrStatus.notMarked,
                      ),
                ),
                MockupSelectablePill<WitrStatus>(
                  label: l10n.prayed,
                  value: WitrStatus.prayed,
                  selectedValue: witr,
                  activeColor: greenColor,
                  onTap: () => ref
                      .read(prayerRepositoryProvider)
                      .updateWitrStatus(
                        prayerLogId: log.id,
                        status: WitrStatus.prayed,
                      ),
                ),
                MockupSelectablePill<WitrStatus>(
                  label: l10n.missed,
                  value: WitrStatus.missed,
                  selectedValue: witr,
                  activeColor: redColor,
                  onTap: () => ref
                      .read(prayerRepositoryProvider)
                      .updateWitrStatus(
                        prayerLogId: log.id,
                        status: WitrStatus.missed,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // 5. Gorgeous note card display matching mockup Note Container
        if (log.note != null && log.note!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isDark ? tokens.cardBackground : const Color(0xFFFCFAF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? tokens.borderColor : const Color(0xFFF3EAD1).withValues(alpha: 0.5),
                width: 1.0,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.sticky_note_2_outlined,
                  color: goldColor,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.note,
                        style: textTheme.labelSmall?.copyWith(
                          color: goldColor,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        log.note!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontSize: 13,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => showPrayerNoteSheet(context, ref, log),
                  child: Icon(
                    Icons.edit_outlined,
                    color: goldColor,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _updateFard(
    WidgetRef ref,
    FardStatus status, {
    PunctualityStatus? punctuality,
    JamaatStatus? jamaat,
  }) {
    return ref
        .read(prayerRepositoryProvider)
        .updateFardStatus(
          prayerLogId: log.id,
          fardStatus: status,
          punctualityStatus: punctuality,
          jamaatStatus: jamaat,
        );
  }
}
