import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_utils.dart';

final selectedPrayerDateProvider =
    NotifierProvider<SelectedPrayerDateController, DateTime>(
      SelectedPrayerDateController.new,
    );

class SelectedPrayerDateController extends Notifier<DateTime> {
  @override
  DateTime build() => AppDateUtils.dateOnly(DateTime.now());

  void previousDay() {
    state = AppDateUtils.dateOnly(state.subtract(const Duration(days: 1)));
  }

  void nextDay() {
    final today = AppDateUtils.dateOnly(DateTime.now());
    final next = AppDateUtils.dateOnly(state.add(const Duration(days: 1)));
    if (next.isAfter(today)) return;
    state = next;
  }

  void today() {
    state = AppDateUtils.dateOnly(DateTime.now());
  }
}
