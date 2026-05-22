import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/kaza_repository.dart';
import 'providers/selected_kaza_date_controller.dart';
import 'widgets/kaza_body.dart';
import 'widgets/prayer_helpers.dart';

class KazaScreen extends ConsumerWidget {
  const KazaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackers = ref.watch(kazaTrackersProvider);
    final selectedDate = ref.watch(selectedKazaDateProvider);
    final kazaLogs = ref.watch(kazaLogsForDateProvider(selectedDate));

    return PremiumPageScaffold(
      children: [
        trackers.when(
          data: (trackerList) => kazaLogs.when(
            data: (logs) => KazaBody(
              trackers: trackerList,
              logs: logs,
              selectedDate: selectedDate,
            ),
            loading: () =>
                PremiumLoadingCard(accentColor: context.tokens.prayerAccent),
            error: (e, _) =>
                PremiumErrorCard(message: getLocalizedError(context, e)),
          ),
          loading: () =>
              PremiumLoadingCard(accentColor: context.tokens.prayerAccent),
          error: (e, _) =>
              PremiumErrorCard(message: getLocalizedError(context, e)),
        ),
      ],
    );
  }
}
