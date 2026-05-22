import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/utils/app_date_utils.dart';

final selectedDailyAmalDateProvider =
    NotifierProvider<SelectedDailyAmalDateController, DateTime>(
      SelectedDailyAmalDateController.new,
    );

class SelectedDailyAmalDateController extends Notifier<DateTime> {
  @override
  DateTime build() => AppDateUtils.dateOnly(DateTime.now());

  void previousDay() {
    state = AppDateUtils.dateOnly(state.subtract(const Duration(days: 1)));
  }

  void nextDay() {
    state = AppDateUtils.dateOnly(state.add(const Duration(days: 1)));
  }

  void today() {
    state = AppDateUtils.dateOnly(DateTime.now());
  }
}
