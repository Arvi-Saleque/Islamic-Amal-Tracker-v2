part of '../stats_screen.dart';

final selectedStatsModeControllerProvider =
    NotifierProvider<SelectedStatsModeController, StatsViewMode>(
      SelectedStatsModeController.new,
    );

class SelectedStatsModeController extends Notifier<StatsViewMode> {
  @override
  StatsViewMode build() => StatsViewMode.daily;

  void select(StatsViewMode mode) {
    state = mode;
  }
}
