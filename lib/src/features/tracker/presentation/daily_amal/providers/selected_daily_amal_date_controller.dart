import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/utils/app_date_utils.dart';
import '../../../../../core/utils/tracker_edit_date_policy.dart';
import '../../../../../shared/providers/rollover_aware_date_controller.dart';

final selectedDailyAmalDateProvider =
    NotifierProvider<SelectedDailyAmalDateController, DateTime>(
      SelectedDailyAmalDateController.new,
    );

class SelectedDailyAmalDateController extends RolloverAwareDateController {
  void selectDate(DateTime date) {
    final normalizedDate = AppDateUtils.dateOnly(date);
    if (!TrackerEditDatePolicy.canEdit(
      normalizedDate,
      now: currentDeviceTime,
    )) {
      return;
    }

    state = normalizedDate;
  }

  void previousDay() {
    selectDate(state.subtract(const Duration(days: 1)));
  }

  void nextDay() {
    selectDate(state.add(const Duration(days: 1)));
  }

  void today() {
    selectDate(currentDeviceTime);
  }
}
