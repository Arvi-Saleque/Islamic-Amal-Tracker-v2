part of '../prayer_screen.dart';

final selectedPrayerDateProvider =
    NotifierProvider<_SelectedPrayerDateController, DateTime>(
      _SelectedPrayerDateController.new,
    );

class _SelectedPrayerDateController extends Notifier<DateTime> {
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

final expandedPrayerLogIdProvider =
    NotifierProvider<_ExpandedPrayerLogController, String?>(
      _ExpandedPrayerLogController.new,
    );

class _ExpandedPrayerLogController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String prayerLogId) {
    state = prayerLogId;
  }
}

final prayerScreenBootstrapProvider = FutureProvider.family<void, DateTime>((
  ref,
  date,
) async {
  await ref.watch(databaseSeedProvider.future);
  final jumuahTrackingEnabled = await ref.watch(
    jumuahTrackingEnabledProvider.future,
  );
  await ref
      .watch(prayerRepositoryProvider)
      .ensurePrayerLogsForDate(
        date,
        jumuahTrackingEnabled: jumuahTrackingEnabled,
      );
});

final prayerScreenLogsProvider =
    StreamProvider.family<List<PrayerLog>, DateTime>((ref, date) {
      ref.watch(prayerScreenBootstrapProvider(date));
      return ref.watch(prayerRepositoryProvider).watchPrayerLogsForDate(date);
    });
