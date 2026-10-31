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

  void pick(AmalViewChoice? choice) => state = choice;
}
