import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/prayer_repository.dart';
import 'prayer_helpers.dart';
import 'prayer_note_card.dart';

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
            fontWeight: FontWeight.w900,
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
              onTap: () => _updateJumuah(ref, JumuahStatus.prayedJumuah),
            ),
            PremiumSelectablePill(
              icon: Icons.radio_button_unchecked_rounded,
              label: l10n.pending,
              selected: status == JumuahStatus.notMarked,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateJumuah(ref, JumuahStatus.notMarked),
            ),
            PremiumSelectablePill(
              label: l10n.dhuhrPrayedInstead,
              selected: status == JumuahStatus.prayedDhuhrInstead,
              accent: tokens.warning,
              onTap: () => _updateJumuah(ref, JumuahStatus.prayedDhuhrInstead),
            ),
            PremiumSelectablePill(
              label: l10n.missed,
              selected: status == JumuahStatus.missed,
              accent: colorScheme.error,
              onTap: () => _updateJumuah(ref, JumuahStatus.missed),
            ),
            PremiumSelectablePill(
              label: l10n.excused,
              selected: status == JumuahStatus.excused,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateJumuah(ref, JumuahStatus.excused),
            ),
          ],
        ),
        if (log.note != null && log.note!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          PrayerNoteCard(log: log),
        ],
      ],
    );
  }

  Future<void> _updateJumuah(WidgetRef ref, JumuahStatus status) {
    return ref
        .read(prayerRepositoryProvider)
        .updateJumuahStatus(prayerLogId: log.id, status: status);
  }
}
