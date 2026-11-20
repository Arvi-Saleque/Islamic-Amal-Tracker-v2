import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/amal_time_group.dart';

/// What a page with a sun path (Amal, Dhikr, Reading) shows under it: the
/// whole list, or one prayer's times only, or one of those times.
class AmalViewChoice {
  const AmalViewChoice.all() : group = null, timeKey = null;
  const AmalViewChoice.group(AmalTimeGroup this.group, {this.timeKey});

  final AmalTimeGroup? group;

  /// One routine time of [group], picked in the chips under the sun path
  /// (a `TimeSectionItems.key`); null = all of the group's times.
  final String? timeKey;

  bool get isAll => group == null;

  @override
  bool operator ==(Object other) =>
      other is AmalViewChoice &&
      other.group == group &&
      other.timeKey == timeKey;

  @override
  int get hashCode => Object.hash(group, timeKey);
}

typedef SectionToggleProvider =
    NotifierProvider<AmalSectionToggleController, Map<String, bool>>;

/// The user's pick on a page's sun path; null = not picked yet, then the
/// page opens at the time of day it is (or the list, see the dashboard).
/// One pair of providers per page, so each page keeps its own pick.
final amalViewChoiceProvider = _viewChoice(amalSectionToggleProvider);
final dhikrViewChoiceProvider = _viewChoice(dhikrSectionToggleProvider);
final readingViewChoiceProvider = _viewChoice(readingSectionToggleProvider);

NotifierProvider<AmalViewChoiceController, AmalViewChoice?> _viewChoice(
  SectionToggleProvider toggles,
) => NotifierProvider<AmalViewChoiceController, AmalViewChoice?>(
  () => AmalViewChoiceController(toggles),
);

class AmalViewChoiceController extends Notifier<AmalViewChoice?> {
  AmalViewChoiceController(this._toggles);

  final SectionToggleProvider _toggles;

  @override
  AmalViewChoice? build() => null;

  /// Picks a view; the per-time open/closed toggles start over, so the
  /// picked prayer's times are open again.
  void pick(AmalViewChoice? choice) {
    state = choice;
    ref.read(_toggles.notifier).clear();
  }
}

/// In the by-time view, the times the user opened or closed by tapping
/// (key -> open). A time not in here is open when it belongs to the picked
/// prayer. Kept for the session, one per page.
final amalSectionToggleProvider = SectionToggleProvider(
  AmalSectionToggleController.new,
);
final dhikrSectionToggleProvider = SectionToggleProvider(
  AmalSectionToggleController.new,
);
final readingSectionToggleProvider = SectionToggleProvider(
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
