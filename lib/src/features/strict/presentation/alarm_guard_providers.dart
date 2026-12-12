import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/alarm_guard_api.dart';

final alarmGuardApiProvider = Provider<AlarmGuardApi>(
  (ref) => const MethodChannelAlarmGuardApi(),
);

/// Read again after the user comes back from Android's settings.
final alarmGuardStatusProvider = FutureProvider<AlarmGuardStatus>(
  (ref) => ref.watch(alarmGuardApiProvider).status(),
);
