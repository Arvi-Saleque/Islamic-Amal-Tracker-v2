import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/partner_sharing_controller.dart';
import 'sharing_showcase.dart';
import 'widgets/friend_sharing_card.dart';

class FriendSharingScreen extends ConsumerStatefulWidget {
  const FriendSharingScreen({super.key});

  @override
  ConsumerState<FriendSharingScreen> createState() =>
      _FriendSharingScreenState();
}

class _FriendSharingScreenState extends ConsumerState<FriendSharingScreen> {
  bool _showcaseStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryStartShowcase());
  }

  void _tryStartShowcase() {
    if (_showcaseStarted || !mounted) return;
    final state = ref.read(partnerSharingControllerProvider);
    if (state.isLoading) return;

    final hasAcceptedFriends =
        (state.partnerStatus?.acceptedFriends.isNotEmpty ?? false);
    final config = SharingShowcase.config(
      context,
      hasAcceptedFriends: hasAcceptedFriends,
    );

    for (final step in config.steps) {
      if (step.key.currentContext == null) return;
    }
    _showcaseStarted = true;

    final tourController = ref.read(showcaseTourControllerProvider);
    final pendingReplay = ref.read(pendingShowcaseReplayProvider);

    if (pendingReplay == ShowcaseTourId.sharing) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(partnerSharingControllerProvider, (previous, next) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryStartShowcase());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryStartShowcase());

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(partnerSharingControllerProvider.notifier).loadStatus();
      },
      children: const [FriendSharingCard()],
    );
  }
}
