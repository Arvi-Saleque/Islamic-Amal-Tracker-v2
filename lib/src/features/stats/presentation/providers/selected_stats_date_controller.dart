part of '../stats_screen.dart';

final selectedStatsDateControllerProvider =
    NotifierProvider<SelectedStatsDateController, DateTime>(
      SelectedStatsDateController.new,
    );

class SelectedStatsDateController extends Notifier<DateTime> {
  @override
  DateTime build() => AppDateUtils.dateOnly(DateTime.now());

  void select(DateTime date) {
    state = AppDateUtils.dateOnly(date);
  }
}
