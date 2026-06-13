import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_utils.dart';

final selectedKazaDateProvider =
    NotifierProvider<SelectedKazaDateController, DateTime>(
      SelectedKazaDateController.new,
    );

class SelectedKazaDateController extends Notifier<DateTime> {
  @override
  DateTime build() => AppDateUtils.dateOnly(DateTime.now());

  void previousDay() =>
      state = AppDateUtils.dateOnly(state.subtract(const Duration(days: 1)));

  void nextDay() =>
      state = AppDateUtils.dateOnly(state.add(const Duration(days: 1)));

  void today() => state = AppDateUtils.dateOnly(DateTime.now());

  void setDate(DateTime date) => state = AppDateUtils.dateOnly(date);
}
