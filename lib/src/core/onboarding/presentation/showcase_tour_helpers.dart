import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/showcase_tour_providers.dart';
import '../domain/showcase_tour_config.dart';
import 'iam_showcase_target.dart';

/// Wraps [child] as the step of [config] whose key is [key]; [child] as it
/// is when the tour has no such step (it is left out on this screen).
Widget showcaseStepTarget({
  required ShowcaseTourConfig config,
  required GlobalKey key,
  required Widget child,
  BorderRadius? borderRadius,
}) {
  final index = config.steps.indexWhere((step) => step.key == key);
  if (index == -1) return child;
  final step = config.steps[index];
  return IamShowcaseTarget(
    showcaseKey: step.key,
    tourId: config.tourId,
    title: step.title,
    description: step.description,
    stepIndex: index + 1,
    totalSteps: config.steps.length,
    targetBorderRadius: borderRadius ?? step.targetBorderRadius,
    child: child,
  );
}

/// Starts [config]: forced when the App guide queued a replay of it, else
/// once, on the first visit.
void startShowcaseTour(
  BuildContext context,
  WidgetRef ref,
  ShowcaseTourConfig config,
) {
  final controller = ref.read(showcaseTourControllerProvider);
  if (ref.read(pendingShowcaseReplayProvider) == config.tourId) {
    ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
    controller.startTour(context, config, force: true);
  } else {
    controller.startTourIfNeeded(context, config);
  }
}
