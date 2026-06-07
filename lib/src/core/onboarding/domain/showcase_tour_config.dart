import 'showcase_tour_id.dart';
import 'showcase_tour_step.dart';

/// Configuration for an entire showcase tour on a specific page.
class ShowcaseTourConfig {
  const ShowcaseTourConfig({
    required this.tourId,
    required this.steps,
    this.autoStart = true,
    this.markCompletedOnSkip = true,
    this.markCompletedOnFinish = true,
  });

  /// The identifier for this tour.
  final ShowcaseTourId tourId;

  /// The ordered sequence of steps in this tour.
  final List<ShowcaseTourStep> steps;

  /// Whether the tour should start automatically when the page renders.
  final bool autoStart;

  /// Whether the tour should be marked as completed if the user skips it.
  final bool markCompletedOnSkip;

  /// Whether the tour should be marked as completed when the user finishes all steps.
  final bool markCompletedOnFinish;
}
