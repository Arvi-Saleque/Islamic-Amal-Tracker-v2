import 'package:flutter/widgets.dart';

/// Represents a single step in a showcase tour.
class ShowcaseTourStep {
  const ShowcaseTourStep({
    required this.key,
    required this.title,
    required this.description,
    this.targetBorderRadius,
    this.tooltipPadding,
    this.disableBarrierInteraction = true,
    this.semanticLabel,
  });

  /// The GlobalKey of the target widget to highlight.
  final GlobalKey key;

  /// The title displayed in the tooltip.
  final String title;

  /// The description displayed in the tooltip.
  final String description;

  /// Optional border radius applied to the highlight around the target widget.
  final BorderRadius? targetBorderRadius;

  /// Optional padding around the target widget highlight.
  final EdgeInsets? tooltipPadding;

  /// If true, the user cannot interact with the barrier (background).
  final bool disableBarrierInteraction;

  /// Optional accessibility label for the target widget.
  final String? semanticLabel;
}
