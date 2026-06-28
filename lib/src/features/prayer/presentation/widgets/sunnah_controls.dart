import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/prayer_repository.dart';
import '../providers/prayer_mutation_controller.dart';
import 'optional_prayer_segment.dart';
import 'prayer_helpers.dart';

class SunnahControls extends ConsumerWidget {
  const SunnahControls({required this.log, super.key});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        if (log.sunnahBeforeRakat > 0)
          OptionalPrayerSegment<SunnahStatus>(
            title: AppTimeFormatter.localizeDigits(
              l10n.sunnahBeforeRakat(log.sunnahBeforeRakat),
              l10n.localeName,
            ),
            value: sunnahStatusFromValue(log.sunnahBeforeStatus),
            prayedValue: SunnahStatus.prayed,
            missedValue: SunnahStatus.missed,
            notMarkedValue: SunnahStatus.notMarked,
            onChanged: (status) => ref
                .read(prayerMutationControllerProvider.notifier)
                .runMutation(
                  context: context,
                  key: '${log.id}_sunnah_before',
                  action: () => ref
                      .read(prayerRepositoryProvider)
                      .updateSunnahBeforeStatus(
                        prayerLogId: log.id,
                        status: status,
                        enforcePrayerPageEditWindow: true,
                      ),
                ),
            labelFor: (status) => sunnahStatusLabel(l10n, status),
          ),
        if (log.sunnahBeforeRakat > 0 && log.sunnahAfterRakat > 0)
          const SizedBox(height: AppSpacing.md),
        if (log.sunnahAfterRakat > 0)
          OptionalPrayerSegment<SunnahStatus>(
            title: AppTimeFormatter.localizeDigits(
              l10n.sunnahAfterRakat(log.sunnahAfterRakat),
              l10n.localeName,
            ),
            value: sunnahStatusFromValue(log.sunnahAfterStatus),
            prayedValue: SunnahStatus.prayed,
            missedValue: SunnahStatus.missed,
            notMarkedValue: SunnahStatus.notMarked,
            onChanged: (status) => ref
                .read(prayerMutationControllerProvider.notifier)
                .runMutation(
                  context: context,
                  key: '${log.id}_sunnah_after',
                  action: () => ref
                      .read(prayerRepositoryProvider)
                      .updateSunnahAfterStatus(
                        prayerLogId: log.id,
                        status: status,
                        enforcePrayerPageEditWindow: true,
                      ),
                ),
            labelFor: (status) => sunnahStatusLabel(l10n, status),
          ),
        if ((log.sunnahBeforeRakat > 0 || log.sunnahAfterRakat > 0) &&
            log.witrRakat > 0)
          const SizedBox(height: AppSpacing.md),
        if (log.witrRakat > 0)
          OptionalPrayerSegment<WitrStatus>(
            title: AppTimeFormatter.localizeDigits(
              l10n.witrRakat(log.witrRakat),
              l10n.localeName,
            ),
            value: witrStatusFromValue(log.witrStatus),
            prayedValue: WitrStatus.prayed,
            missedValue: WitrStatus.missed,
            notMarkedValue: WitrStatus.notMarked,
            onChanged: (status) => ref
                .read(prayerMutationControllerProvider.notifier)
                .runMutation(
                  context: context,
                  key: '${log.id}_witr',
                  action: () => ref
                      .read(prayerRepositoryProvider)
                      .updateWitrStatus(
                        prayerLogId: log.id,
                        status: status,
                        enforcePrayerPageEditWindow: true,
                      ),
                ),
            labelFor: (status) => witrStatusLabel(l10n, status),
          ),
      ],
    );
  }
}
