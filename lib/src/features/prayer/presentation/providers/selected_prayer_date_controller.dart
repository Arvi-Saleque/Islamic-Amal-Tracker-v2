import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/tracker_edit_date_policy.dart';

final selectedPrayerDateProvider =
    NotifierProvider<SelectedPrayerDateController, DateTime>(
      SelectedPrayerDateController.new,
    );

class SelectedPrayerDateController extends Notifier<DateTime> {
  @override
  DateTime build() => AppDateUtils.dateOnly(DateTime.now());

  void selectDate(DateTime date) {
    final normalizedDate = AppDateUtils.dateOnly(date);
    if (!TrackerEditDatePolicy.canEdit(normalizedDate, now: DateTime.now())) {
      return;
    }

    state = normalizedDate;
  }

  void previousDay() {
    selectDate(DateTime(state.year, state.month, state.day - 1));
  }

  void nextDay() {
    selectDate(DateTime(state.year, state.month, state.day + 1));
  }

  void today() {
    selectDate(DateTime.now());
  }
}
