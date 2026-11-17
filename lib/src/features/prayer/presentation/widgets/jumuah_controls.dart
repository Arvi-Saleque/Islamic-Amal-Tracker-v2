import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/prayer_gender_service.dart';
import '../../data/prayer_repository.dart';
import '../../domain/prayer_gender.dart';
import '../providers/prayer_mutation_controller.dart';
import 'prayer_helpers.dart';

class JumuahControls extends ConsumerWidget {
  const JumuahControls({required this.log, super.key});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final status = jumuahStatusFromValue(log.jumuahStatus);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.jumuah,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PremiumSelectablePill(
              icon: Icons.groups_rounded,
              label: l10n.jumuahWithCongregation,
              selected: status == JumuahStatus.prayedJumuah,
              accent: tokens.prayer,
              onTap: () =>
                  _updateJumuah(context, ref, JumuahStatus.prayedJumuah),
            ),
            PremiumSelectablePill(
              icon: Icons.radio_button_unchecked_rounded,
              label: l10n.pending,
              selected: status == JumuahStatus.notMarked,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateJumuah(context, ref, JumuahStatus.notMarked),
            ),
            PremiumSelectablePill(
              label: l10n.missed,
              selected: status == JumuahStatus.missed,
              accent: colorScheme.error,
              onTap: () => _updateJumuah(context, ref, JumuahStatus.missed),
            ),
            // Not for men (gender plan); an old mark still shows.
            if (excusedAllowedFor(ref.watch(prayerGenderProvider).value) ||
                status == JumuahStatus.excused)
              PremiumSelectablePill(
                label: l10n.excused,
                selected: status == JumuahStatus.excused,
                accent: colorScheme.onSurfaceVariant,
                onTap: () => _updateJumuah(context, ref, JumuahStatus.excused),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _updateJumuah(
    BuildContext context,
    WidgetRef ref,
    JumuahStatus status,
  ) {
    return ref
        .read(prayerMutationControllerProvider.notifier)
        .runMutation(
          context: context,
          key: '${log.id}_jumuah',
          action: () => ref
              .read(prayerRepositoryProvider)
              .updateJumuahStatus(
                prayerLogId: log.id,
                status: status,
                enforcePrayerPageEditWindow: true,
              ),
        );
  }
}
