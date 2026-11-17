import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../settings/data/settings_repository.dart';
import '../../data/prayer_gender_service.dart';
import '../../data/prayer_repository.dart';
import '../../domain/prayer_gender.dart';
import '../providers/prayer_mutation_controller.dart';
import 'prayer_helpers.dart';

/// True when the fard (or Jumu'ah) of [log] is marked excused.
bool isPrayerExcusedLog(PrayerLog log) => log.isJumuah
    ? log.jumuahStatus == JumuahStatus.excused.value
    : log.fardStatus == FardStatus.excused.value;

/// Synced app setting that remembers the whole-day switch for one day
/// ("1" = on; cleared when switched off). A single excused prayer never
/// turns it on.
String prayerDayExcusedSettingKey(DateTime day) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'prayer.day_excused.${day.year}-${two(day.month)}-${two(day.day)}';
}

final prayerDayExcusedFlagProvider = StreamProvider.family<bool, String>((
  ref,
  settingKey,
) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(settingKey)
      .map((value) => value == '1');
});

/// The prayers the switch changes: turning on excuses every prayer that is
/// not done; turning off puts the excused ones back to "not marked".
List<PrayerLog> dayExcusedTargets(List<PrayerLog> logs, {required bool on}) => [
  for (final log in logs)
    if (on
        ? !isPrayerExcusedLog(log) &&
              !isPrayerCompleted(log) &&
              !isPrayerKaza(log)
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
    // Not for men (gender plan, 2026-11-17).
    if (!excusedAllowedFor(ref.watch(prayerGenderProvider).value)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settingKey = prayerDayExcusedSettingKey(logs.first.prayerDate);
    final on =
        ref.watch(prayerDayExcusedFlagProvider(settingKey)).asData?.value ??
        false;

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
                    final settings = ref.read(settingsRepositoryProvider);
                    if (value) {
                      await settings.setSettingValue(settingKey, '1');
                    } else {
                      await settings.clearSettingValue(settingKey);
                    }
                  },
                ),
          ),
        ],
      ),
    );
  }
}
