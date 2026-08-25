part of '../stats_screen.dart';

final selectedStatsDateProvider =
    NotifierProvider<SelectedStatsDateController, DateTime>(
      SelectedStatsDateController.new,
    );

class SelectedStatsDateController extends RolloverAwareDateController {
  void select(DateTime date) {
    state = AppDateUtils.dateOnly(date);
  }
}
