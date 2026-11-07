import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/prayer_repository.dart';
import '../providers/prayer_mutation_controller.dart';
import 'prayer_helpers.dart';

/// True when the fard (or Jumu'ah) of [log] is marked excused.
bool isPrayerExcusedLog(PrayerLog log) => log.isJumuah
    ? log.jumuahStatus == JumuahStatus.excused.value
    : log.fardStatus == FardStatus.excused.value;

/// The whole-day "excused" switch is on when at least one prayer of the day
/// is excused and every other one is done (prayed or kaza): turning it on
/// never overwrites a prayer that was already marked done.
bool isDayExcused(List<PrayerLog> logs) =>
    logs.any(isPrayerExcusedLog) &&
    logs.every(
      (log) =>
          isPrayerExcusedLog(log) || isPrayerCompleted(log) || isPrayerKaza(log),
    );

/// The prayers the switch changes: turning on excuses every prayer that is
/// not done; turning off puts the excused ones back to "not marked".
List<PrayerLog> dayExcusedTargets(List<PrayerLog> logs, {required bool on}) => [
  for (final log in logs)
    if (on
        ? !isPrayerExcusedLog(log) && !isPrayerCompleted(log) && !isPrayerKaza(log)
        : isPrayerExcusedLog(log))
      log,
];

/// "Excused all day" (period, illness): excuses the day's open prayers in
/// one tap. Single prayers are excused from their own card.
class PrayerDayExcusedCard extends ConsumerWidget {
  const PrayerDayExcusedCard({required this.logs, super.key});

  final List<PrayerLog> logs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (logs.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final on = isDayExcused(logs);

    return PremiumCard(
      child: Row(
        children: [
          Icon(Icons.spa_outlined, color: tokens.textSecondary, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.prayerDayExcusedTitle,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.prayerDayExcusedHint,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Switch.adaptive(
            key: const ValueKey('prayer-day-excused'),
            value: on,
            onChanged: (value) => ref
                .read(prayerMutationControllerProvider.notifier)
                .runMutation(
                  context: context,
                  key: 'prayer_day_excused',
                  action: () async {
                    final repository = ref.read(prayerRepositoryProvider);
                    for (final log in dayExcusedTargets(logs, on: value)) {
                      if (log.isJumuah) {
                        await repository.updateJumuahStatus(
                          prayerLogId: log.id,
                          enforcePrayerPageEditWindow: true,
                          status: value
                              ? JumuahStatus.excused
                              : JumuahStatus.notMarked,
                        );
                      } else {
                        await repository.updateFardStatus(
                          prayerLogId: log.id,
                          enforcePrayerPageEditWindow: true,
                          fardStatus: value
                              ? FardStatus.excused
                              : FardStatus.notMarked,
                        );
                      }
                    }
                  },
                ),
          ),
        ],
      ),
    );
  }
}
