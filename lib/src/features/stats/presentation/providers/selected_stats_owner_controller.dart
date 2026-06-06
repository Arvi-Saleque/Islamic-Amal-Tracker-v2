part of '../stats_screen.dart';

enum StatsOwner { me, partner }

final selectedStatsOwnerProvider =
    NotifierProvider<SelectedStatsOwnerController, StatsOwner>(
      SelectedStatsOwnerController.new,
    );

class SelectedStatsOwnerController extends Notifier<StatsOwner> {
  @override
  StatsOwner build() => StatsOwner.me;

  void select(StatsOwner owner) {
    state = owner;
  }
}
