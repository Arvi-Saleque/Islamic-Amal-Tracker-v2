part of '../stats_screen.dart';

final selectedStatsModeProvider =
    NotifierProvider<SelectedStatsModeController, StatsViewMode>(
      SelectedStatsModeController.new,
    );

class SelectedStatsModeController extends Notifier<StatsViewMode> {
  @override
  StatsViewMode build() => StatsViewMode.today;

  void select(StatsViewMode mode) {
    state = mode;
  }
}
