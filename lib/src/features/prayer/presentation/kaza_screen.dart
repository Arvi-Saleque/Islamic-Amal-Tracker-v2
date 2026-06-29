import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/kaza_repository.dart';
import 'providers/selected_kaza_date_controller.dart';
import 'widgets/kaza_body.dart';
import 'widgets/prayer_helpers.dart';

import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import 'kaza_showcase.dart';

class KazaScreen extends ConsumerStatefulWidget {
  const KazaScreen({super.key});

  @override
  ConsumerState<KazaScreen> createState() => _KazaScreenState();
}

class _KazaScreenState extends ConsumerState<KazaScreen> {
  bool _isKazaShowcaseStartScheduled = false;

  void _checkAndStartKazaShowcase(DateTime selectedDate) {
    final dashboard = ref.read(kazaDashboardProvider(selectedDate));

    if (dashboard is! AsyncData || dashboard.isLoading) return;
    if (_isKazaShowcaseStartScheduled) return;

    _isKazaShowcaseStartScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isKazaShowcaseStartScheduled = false;

      if (!mounted) return;

      final latestDashboard = ref.read(kazaDashboardProvider(selectedDate));

      if (latestDashboard is AsyncData && !latestDashboard.isLoading) {
        _handleKazaShowcaseStart();
      }
    });
  }

  void _handleKazaShowcaseStart() {
    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final tourController = ref.read(showcaseTourControllerProvider);
    final config = KazaShowcase.config(context);

    if (pendingReplay == ShowcaseTourId.kaza) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedKazaDateProvider);

    // If data just finished loading, we might need to start the showcase
    ref.listen<AsyncValue<KazaDashboardData>>(
      kazaDashboardProvider(selectedDate),
      (previous, next) {
        if (next is AsyncData && !next.isLoading) {
          _checkAndStartKazaShowcase(selectedDate);
        }
      },
    );

    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (
      previous,
      next,
    ) {
      if (next == ShowcaseTourId.kaza) {
        _checkAndStartKazaShowcase(selectedDate);
      }
    });

    final dashboard = ref.watch(kazaDashboardProvider(selectedDate));

    // Covers the case where dashboard data was already cached.
    _checkAndStartKazaShowcase(selectedDate);

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(phase6ManualPushControllerProvider.notifier).forcePush();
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
