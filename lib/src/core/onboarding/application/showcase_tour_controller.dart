import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:showcaseview/showcaseview.dart';

import '../data/showcase_tour_storage.dart';
import '../domain/showcase_onboarding_version.dart';
import '../domain/showcase_tour_config.dart';
import '../domain/showcase_tour_id.dart';
import '../utils/showcase_post_frame_runner.dart';
import '../utils/showcase_route_guard.dart';

/// Manages the state and execution of showcase tours.
class ShowcaseTourController {
  ShowcaseTourController({required this.storage, this.enableAutoStart = true});

  final ShowcaseTourStorage storage;

  /// Whether auto-start is allowed. Defaults to true in production, false in tests.
  final bool enableAutoStart;

  /// Tracks active tours to prevent duplicate starts.
  final Set<ShowcaseTourId> _activeTours = {};

  bool _versionHandled = false;

  /// Waiters of [whenFinished], completed when the tour ends either way.
  final Map<ShowcaseTourId, Completer<void>> _finished = {};

  /// Completes when tour [id] is completed or skipped in this app run (the
  /// "what's new" popup waits for the home tour on a fresh install).
  Future<void> whenFinished(ShowcaseTourId id) =>
      _finished.putIfAbsent(id, Completer<void>.new).future;

  void _markFinished(ShowcaseTourId id) {
    final waiter = _finished.remove(id);
    if (waiter != null && !waiter.isCompleted) waiter.complete();
  }

  /// Ensures the stored onboarding version is up to date, resetting tours if needed.
  Future<void> handleOnboardingVersion() async {
    if (_versionHandled) return;
    _versionHandled = true;

    final shouldReset = await storage.shouldResetForVersion(
      currentShowcaseOnboardingVersion,
    );
    if (shouldReset) {
      await storage.markAllIncompleteForNewVersion(
        currentShowcaseOnboardingVersion,
      );
    } else {
      // Just ensure the version is recorded (e.g. fresh install).
      final stored = await storage.getStoredOnboardingVersion();
      if (stored == null) {
        await storage.setStoredOnboardingVersion(
          currentShowcaseOnboardingVersion,
        );
      }
    }
  }

  /// Checks if a tour should automatically start.
  Future<bool> shouldAutoStart(ShowcaseTourId id) async {
    if (!enableAutoStart) return false;

    await handleOnboardingVersion();

    if (_activeTours.contains(id)) return false;
    final completed = await storage.isTourCompleted(id);
    return !completed;
  }

  /// Attempts to start a tour if it's configured to auto-start and hasn't been completed.
  Future<void> startTourIfNeeded(
    BuildContext context,
    ShowcaseTourConfig config,
  ) async {
    if (!config.autoStart) return;
    if (config.steps.isEmpty) return;

    final shouldStart = await shouldAutoStart(config.tourId);
    if (shouldStart) {
      // Ignore context across async gap because we validate route and mounted later.
      if (!context.mounted) return;
      await startTour(context, config);
    }
  }

  /// Starts a tour, safely delaying until the next frame to ensure the widget tree is ready.
  Future<void> startTour(
    BuildContext context,
    ShowcaseTourConfig config, {
    bool force = false,
  }) async {
    if (config.steps.isEmpty) return;
    if (_activeTours.contains(config.tourId)) return;

    if (!force) {
      final isCompleted = await storage.isTourCompleted(config.tourId);
      if (isCompleted) return;
    }

    _activeTours.add(config.tourId);

    if (!context.mounted) return;

    runShowcasePostFrame(context, () {
      if (!isRouteActive(context)) {
        _activeTours.remove(config.tourId);
        return;
      }

      try {
        final keys = config.steps.map((step) => step.key).toList();
        // ignore: deprecated_member_use
        ShowCaseWidget.of(context).startShowCase(keys);
      } catch (e) {
        // ShowCaseWidget might not be in the tree.
        _activeTours.remove(config.tourId);
      }
    });
  }

  /// Marks a tour as completed in storage.
  Future<void> completeTour(ShowcaseTourId id) async {
    _activeTours.remove(id);
    await storage.markTourCompleted(id);
    _markFinished(id);
  }

  /// Handles when a user skips a tour.
  Future<void> skipTour(
    ShowcaseTourId id, {
    required bool markCompleted,
  }) async {
    _activeTours.remove(id);
    if (markCompleted) {
      await storage.markTourCompleted(id);
    }
    _markFinished(id);
  }

  /// Resets a single tour's completion status.
  Future<void> resetTour(ShowcaseTourId id) async {
    _activeTours.remove(id);
    await storage.resetTour(id);
  }

  /// Resets all tours.
  Future<void> resetAllTours() async {
    _activeTours.clear();
    await storage.resetAllTours();
  }
}
