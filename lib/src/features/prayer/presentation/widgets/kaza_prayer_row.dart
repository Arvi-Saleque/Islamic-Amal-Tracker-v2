import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/prayer_repository.dart';
import 'kaza_helpers.dart';
import 'prayer_helpers.dart';
import '../providers/prayer_mutation_controller.dart';

class KazaPrayerRow extends ConsumerWidget {
  const KazaPrayerRow({required this.log, super.key});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final status = fardStatusFromValue(log.fardStatus);
    final isDone = status == FardStatus.kaza;
    final accent = isDone ? tokens.success : tokens.warning;

    return kazaPanelCard(
      context,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            PremiumRoundIconBadge(
              icon: isDone
                  ? Icons.check_circle_outline_rounded
                  : Icons.schedule_rounded,
              accent: accent,
              size: 40,
              iconSize: 20,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prayerNameLabel(l10n, log.prayerName),
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isDone ? l10n.kazaDone : l10n.missed,
                    style: textTheme.bodySmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            TextButton.icon(
              onPressed:
                  ref.watch(prayerMutationControllerProvider).contains(log.id)
                  ? null
                  : () => _toggleKaza(context, ref, isDone),
              icon: Icon(
                isDone ? Icons.undo_rounded : Icons.check_rounded,
                size: 16,
              ),
              label: Text(isDone ? l10n.undo : l10n.kazaMarkDone),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleKaza(
    BuildContext context,
    WidgetRef ref,
    bool isDone,
  ) async {
    await ref
        .read(prayerMutationControllerProvider.notifier)
        .runMutation(
          context: context,
          key: log.id,
          action: () => ref
              .read(prayerRepositoryProvider)
              .updateFardStatus(
                prayerLogId: log.id,
                fardStatus: isDone ? FardStatus.missed : FardStatus.kaza,
              ),
        );
  }
}
