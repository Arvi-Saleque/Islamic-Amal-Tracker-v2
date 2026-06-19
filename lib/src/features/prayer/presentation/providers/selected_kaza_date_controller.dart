import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_utils.dart';

final selectedKazaDateProvider =
    NotifierProvider<SelectedKazaDateController, DateTime>(
      SelectedKazaDateController.new,
    );

class SelectedKazaDateController extends Notifier<DateTime> {
  @override
  DateTime build() => AppDateUtils.dateOnly(DateTime.now());

  void previousDay() {
    final prev = AppDateUtils.dateOnly(state.subtract(const Duration(days: 1)));
    final now = DateTime.now();
    if (prev.month == now.month && prev.year == now.year) {
      state = prev;
    }
  }

  void nextDay() {
    final next = AppDateUtils.dateOnly(state.add(const Duration(days: 1)));
    final now = DateTime.now();
    if (next.month == now.month &&
        next.year == now.year &&
        !next.isAfter(now)) {
      state = next;
    }
  }

  void today() => state = AppDateUtils.dateOnly(DateTime.now());

  void setDate(DateTime date) {
    final now = DateTime.now();
    if (date.month == now.month &&
        date.year == now.year &&
        !date.isAfter(now)) {
      state = AppDateUtils.dateOnly(date);
    }
  }
}
