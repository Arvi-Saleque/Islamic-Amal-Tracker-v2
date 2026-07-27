import 'package:flutter_riverpod/flutter_riverpod.dart';

final expandedPrayerLogIdProvider =
    NotifierProvider<ExpandedPrayerLogController, String?>(
      ExpandedPrayerLogController.new,
    );

class ExpandedPrayerLogController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String prayerLogId) {
    if (state == prayerLogId) {
      state = '_closed_';
    } else {
      state = prayerLogId;
    }
  }

  void lock(String prayerLogId) {
    state = prayerLogId;
  }
}
