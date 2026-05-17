import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/prayer_repository.dart';
import 'jumuah_controls.dart';
import 'prayer_helpers.dart';
import 'prayer_note_card.dart';
import 'sunnah_controls.dart';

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
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final fardStatus = fardStatusFromValue(log.fardStatus);
    final punctualityStatus = punctualityStatusFromValue(log.punctualityStatus);
    final jamaatStatus = jamaatStatusFromValue(log.jamaatStatus);
    final isFardPrayed = fardStatus == FardStatus.prayed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.fard,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PremiumSelectablePill(
              icon: Icons.check_rounded,
              label: l10n.onTime,
              selected:
                  isFardPrayed && punctualityStatus == PunctualityStatus.onTime,
              accent: tokens.prayer,
              onTap: () => _updateFard(
                ref,
                FardStatus.prayed,
                punctuality: PunctualityStatus.onTime,
                jamaat: jamaatStatus == JamaatStatus.notApplicable
                    ? JamaatStatus.congregation
                    : jamaatStatus,
              ),
            ),
            PremiumSelectablePill(
              icon: Icons.radio_button_unchecked_rounded,
              label: l10n.pending,
              selected: fardStatus == FardStatus.notMarked,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateFard(ref, FardStatus.notMarked),
            ),
            PremiumSelectablePill(
              label: l10n.late,
              selected:
                  isFardPrayed &&
                  punctualityStatus == PunctualityStatus.lateWithinTime,
              accent: tokens.warning,
              onTap: () => _updateFard(
                ref,
                FardStatus.prayed,
                punctuality: PunctualityStatus.lateWithinTime,
                jamaat: jamaatStatus == JamaatStatus.notApplicable
                    ? JamaatStatus.alone
                    : jamaatStatus,
              ),
            ),
            PremiumSelectablePill(
              label: l10n.kaza,
              selected: fardStatus == FardStatus.kaza,
              accent: tokens.warning,
              onTap: () => _updateFard(ref, FardStatus.kaza),
            ),
            PremiumSelectablePill(
              label: l10n.missed,
              selected: fardStatus == FardStatus.missed,
              accent: colorScheme.error,
              onTap: () => _updateFard(ref, FardStatus.missed),
            ),
            PremiumSelectablePill(
              label: l10n.excused,
              selected: fardStatus == FardStatus.excused,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateFard(ref, FardStatus.excused),
            ),
          ],
        ),
        if (isFardPrayed) ...[
          const SizedBox(height: AppSpacing.md),
          PremiumSegmentedControl<JamaatStatus>(
            value: jamaatStatus == JamaatStatus.notApplicable
                ? JamaatStatus.alone
                : jamaatStatus,
            accent: tokens.prayer,
            options: [
              PremiumSegmentedOption(
                value: JamaatStatus.congregation,
                icon: Icons.groups_rounded,
                label: l10n.congregation,
              ),
              PremiumSegmentedOption(
                value: JamaatStatus.alone,
                icon: Icons.person_rounded,
                label: l10n.alone,
              ),
            ],
            onChanged: (value) => _updateFard(
              ref,
              FardStatus.prayed,
              punctuality: punctualityStatus == PunctualityStatus.notApplicable
                  ? PunctualityStatus.onTime
                  : punctualityStatus,
              jamaat: value,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        SunnahControls(log: log),
        if (log.note != null && log.note!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          PrayerNoteCard(log: log),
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
