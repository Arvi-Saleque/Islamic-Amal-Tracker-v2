import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/application/phase6_manual_push_controller.dart';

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
    final selectedDate = ref.watch(selectedKazaDateProvider);
    final dashboard = ref.watch(kazaDashboardProvider(selectedDate));

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(syncRunPullOnceProvider)();
            ref.invalidate(kazaDashboardProvider);
      },
      children: [
        dashboard.when(
          data: (data) => KazaBody(data: data, selectedDate: selectedDate),
          loading: () =>
              PremiumLoadingCard(accentColor: context.tokens.prayerAccent),
          error: (e, _) =>
              PremiumErrorCard(message: getLocalizedError(context, e)),
        ),
      ],
    );
  }
}
