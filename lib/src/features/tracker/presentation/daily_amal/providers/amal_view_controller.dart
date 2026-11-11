import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/amal_time_group.dart';

/// What the Amal page shows under the sun path: the whole list, or the
/// by-time view opened at one group.
class AmalViewChoice {
  const AmalViewChoice.all() : group = null;
  const AmalViewChoice.group(AmalTimeGroup this.group);

  final AmalTimeGroup? group;

  bool get isAll => group == null;

  @override
  bool operator ==(Object other) =>
      other is AmalViewChoice && other.group == group;

  @override
  int get hashCode => group.hashCode;
}

/// The user's pick on the sun path; null = not picked yet, then the page
/// opens at the time of day it is (or the list, see the dashboard).
final amalViewChoiceProvider =
    NotifierProvider<AmalViewChoiceController, AmalViewChoice?>(
      AmalViewChoiceController.new,
    );

class AmalViewChoiceController extends Notifier<AmalViewChoice?> {
  @override
  AmalViewChoice? build() => null;

  /// Picks a view; the per-time open/closed toggles start over, so the
  /// picked prayer's times are open again.
  void pick(AmalViewChoice? choice) {
    state = choice;
    ref.read(amalSectionToggleProvider.notifier).clear();
  }
}

/// In the by-time view, the times the user opened or closed by tapping
/// (key -> open). A time not in here is open when it belongs to the picked
/// prayer. Kept for the session.
final amalSectionToggleProvider =
    NotifierProvider<AmalSectionToggleController, Map<String, bool>>(
      AmalSectionToggleController.new,
    );

class AmalSectionToggleController extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() => const {};

  /// Opens a closed time or closes an open one ([open] is how it shows now).
  void toggle(String key, {required bool open}) =>
      state = {...state, key: !open};

  void clear() {
    if (state.isNotEmpty) state = const {};
  }
}

/// Whether a time section shows its amal: the user's tap wins, else open
/// when it belongs to the picked prayer.
bool amalSectionOpen(
  Map<String, bool> toggles,
  String key, {
  required bool inPickedGroup,
}) => toggles[key] ?? inPickedGroup;
