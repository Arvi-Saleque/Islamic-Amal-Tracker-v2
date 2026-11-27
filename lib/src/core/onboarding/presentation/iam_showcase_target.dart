import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:showcaseview/showcaseview.dart';

import '../application/showcase_tour_providers.dart';
import '../domain/showcase_tour_id.dart';
import 'iam_showcase_theme.dart';
import 'iam_showcase_tooltip.dart';

/// Reusable wrapper for a showcase target.
/// Uses [Showcase.withWidget] internally to render the custom [IamShowcaseTooltip].
class IamShowcaseTarget extends ConsumerWidget {
  const IamShowcaseTarget({
    super.key,
    required this.showcaseKey,
    required this.tourId,
    required this.title,
    required this.description,
    required this.stepIndex,
    required this.totalSteps,
    required this.child,
    this.targetBorderRadius,
    this.tooltipPadding,
    this.disableBarrierInteraction = true,
    this.markCompletedOnSkip = true,
    this.markCompletedOnFinish = true,
    this.onNext,
    this.onPrevious,
    this.onFinish,
    this.deferNavigationUntilNextFrame = false,
    this.tooltipPosition,
    this.scrollAlignment = 0.5,
  });

  /// The global key to identify this target.
  final GlobalKey showcaseKey;

  /// The tour ID this target belongs to.
  final ShowcaseTourId tourId;

  /// The title for the tooltip.
  final String title;

  /// The description for the tooltip.
  final String description;

  /// The current step index (1-based).
  final int stepIndex;

  /// The total number of steps in this tour.
  final int totalSteps;

  /// The child widget being highlighted.
  final Widget child;

  /// Optional custom border radius for the highlight.
  final BorderRadius? targetBorderRadius;

  /// Optional padding around the target widget highlight.
  final EdgeInsets? tooltipPadding;

  /// Whether to disable taps on the barrier (background). Defaults to true.
  final bool disableBarrierInteraction;

  /// Whether to mark the tour as completed when skipped. Defaults to true.
  final bool markCompletedOnSkip;

  /// Whether to mark the tour as completed when finished (last step). Defaults to true.
  final bool markCompletedOnFinish;

  /// Optional callback invoked when Next button is pressed.
  final VoidCallback? onNext;

  /// Optional callback invoked when Previous button is pressed.
  final VoidCallback? onPrevious;

  /// Optional callback after the last step's finish button, once the tour
  /// is recorded (e.g. to go on to the next tour of the page).
  final VoidCallback? onFinish;

  /// Waits for callback-driven UI changes to rebuild before moving the overlay.
  final bool deferNavigationUntilNextFrame;

  /// Optional fixed tooltip side for targets that need deterministic placement.
  final TooltipPosition? tooltipPosition;

  /// Alignment used by showcaseview while auto-scrolling the target into view.
  final double scrollAlignment;

  void _navigateAfterCallback({
    required BuildContext context,
    required VoidCallback? callback,
    required VoidCallback navigate,
  }) {
    callback?.call();

    if (callback == null || !deferNavigationUntilNextFrame) {
      navigate();
      return;
    }

    // The callback may switch a retained tab/mode. Give Flutter enough frames
    // to make the destination target visible before advancing the overlay.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        navigate();
      });
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return KeyedSubtree(
      key: showcaseKey,
      child: Showcase.withWidget(
        key: showcaseKey,
        targetBorderRadius:
            targetBorderRadius ??
            BorderRadius.circular(IamShowcaseTheme.targetBorderRadius),
        targetPadding: tooltipPadding ?? const EdgeInsets.all(4),
        disableBarrierInteraction: disableBarrierInteraction,
        tooltipPosition: tooltipPosition,
        scrollAlignment: scrollAlignment,
        onBarrierClick: disableBarrierInteraction
            ? null
            : () {
                ref
                    .read(showcaseTourControllerProvider)
                    .skipTour(tourId, markCompleted: markCompletedOnSkip);
              },
        container: IamShowcaseTooltip(
          title: title,
          description: description,
          currentStep: stepIndex,
          totalSteps: totalSteps,
          onSkip: () {
            // ignore: deprecated_member_use
            ShowCaseWidget.of(context).dismiss();
            ref
                .read(showcaseTourControllerProvider)
                .skipTour(tourId, markCompleted: markCompletedOnSkip);
          },
          onComplete: () {
            // ignore: deprecated_member_use
            ShowCaseWidget.of(context).dismiss();
            final controller = ref.read(showcaseTourControllerProvider);
            final recorded = markCompletedOnFinish
                ? controller.completeTour(tourId)
                : controller.skipTour(tourId, markCompleted: false);
            final finish = onFinish;
            if (finish != null) recorded.then((_) => finish());
          },
          onNext: () {
            _navigateAfterCallback(
              context: context,
              callback: onNext,
              navigate: () {
                // ignore: deprecated_member_use
                ShowCaseWidget.of(context).next();
              },
            );
          },
          onPrevious: () {
            _navigateAfterCallback(
              context: context,
              callback: onPrevious,
              navigate: () {
                // ignore: deprecated_member_use
                ShowCaseWidget.of(context).previous();
              },
            );
          },
        ),
        child: child,
      ),
    );
  }
}
