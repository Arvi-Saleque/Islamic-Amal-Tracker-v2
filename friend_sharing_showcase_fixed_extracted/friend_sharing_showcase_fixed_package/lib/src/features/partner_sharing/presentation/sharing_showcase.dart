import 'package:flutter/material.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_config.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_step.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_target.dart';

enum SharingShowcaseTargetId {
  header,
  summary,
  tabConnected,
  disconnect,
  tabRequests,
  tabAddFriend,
}

class SharingShowcase {
  static final headerKey = GlobalKey(debugLabel: 'sharing_header');
  static final summaryKey = GlobalKey(debugLabel: 'sharing_summary');
  static final connectedTabKey = GlobalKey(debugLabel: 'sharing_tab_connected');
  static final disconnectKey = GlobalKey(debugLabel: 'sharing_disconnect');
  static final requestsTabKey = GlobalKey(debugLabel: 'sharing_tab_requests');
  static final addFriendTabKey = GlobalKey(
    debugLabel: 'sharing_tab_add_friend',
  );

  static GlobalKey keyFor(SharingShowcaseTargetId targetId) {
    return switch (targetId) {
      SharingShowcaseTargetId.header => headerKey,
      SharingShowcaseTargetId.summary => summaryKey,
      SharingShowcaseTargetId.tabConnected => connectedTabKey,
      SharingShowcaseTargetId.disconnect => disconnectKey,
      SharingShowcaseTargetId.tabRequests => requestsTabKey,
      SharingShowcaseTargetId.tabAddFriend => addFriendTabKey,
    };
  }

  static ShowcaseTourConfig config(
    BuildContext context, {
    required bool hasAcceptedFriends,
  }) {
    final l10n = AppLocalizations.of(context);

    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.sharing,
      steps: [
        ShowcaseTourStep(
          key: headerKey,
          title: l10n.showcaseSharingHeaderTitle,
          description: l10n.showcaseSharingHeaderDesc,
        ),
        ShowcaseTourStep(
          key: summaryKey,
          title: l10n.showcaseSharingSummaryTitle,
          description: l10n.showcaseSharingSummaryDesc,
        ),
        ShowcaseTourStep(
          key: connectedTabKey,
          title: l10n.showcaseSharingConnectedTitle,
          description: l10n.showcaseSharingConnectedDesc,
        ),
        if (hasAcceptedFriends)
          ShowcaseTourStep(
            key: disconnectKey,
            title: l10n.showcaseSharingDisconnectTitle,
            description: l10n.showcaseSharingDisconnectDesc,
          ),
        ShowcaseTourStep(
          key: requestsTabKey,
          title: l10n.showcaseSharingPendingTitle,
          description: l10n.showcaseSharingPendingDesc,
        ),
        ShowcaseTourStep(
          key: addFriendTabKey,
          title: l10n.showcaseSharingAddTitle,
          description: l10n.showcaseSharingAddDesc,
        ),
      ],
    );
  }

  static Widget buildTarget({
    required ShowcaseTourConfig config,
    required SharingShowcaseTargetId targetId,
    required Widget child,
    BorderRadius? borderRadius,
  }) {
    final targetKey = keyFor(targetId);
    final index = config.steps.indexWhere((step) => step.key == targetKey);
    if (index == -1) return child;

    final step = config.steps[index];
    return IamShowcaseTarget(
      showcaseKey: step.key,
      tourId: config.tourId,
      title: step.title,
      description: step.description,
      stepIndex: index + 1,
      totalSteps: config.steps.length,
      targetBorderRadius: borderRadius,
      child: child,
    );
  }
}
