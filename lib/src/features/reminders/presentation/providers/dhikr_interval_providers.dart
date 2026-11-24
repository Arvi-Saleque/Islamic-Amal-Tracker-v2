import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/locale_controller.dart';
import '../../data/dhikr_interval_ios_notifications.dart';
import '../../data/dhikr_interval_service.dart';
import '../../data/dhikr_interval_settings.dart';

final dhikrIntervalSettingsProvider =
    StreamProvider.family<DhikrIntervalSettings, DhikrIntervalKind>((
      ref,
      kind,
    ) {
      return ref.watch(dhikrIntervalServiceProvider).watch(kind);
    });

/// When the next Durood/Istighfar reminder rings and which kinds "Not today"
/// silences (Android only).
final dhikrIntervalStatusProvider =
    FutureProvider.autoDispose<DhikrIntervalStatus>((ref) {
      // Refresh whenever either kind's settings change.
      for (final kind in DhikrIntervalKind.values) {
        ref.watch(dhikrIntervalSettingsProvider(kind));
      }
      return ref.watch(dhikrIntervalServiceProvider).status();
    });

/// Today's reminders × count and target of a kind (Settings).
final dhikrIntervalTodayPlanProvider = FutureProvider.autoDispose
    .family<DhikrIntervalTodayPlan, DhikrIntervalKind>((ref, kind) {
      ref.watch(dhikrIntervalSettingsProvider(kind));
      ref.watch(dhikrIntervalStatusProvider);
      return ref.watch(dhikrIntervalServiceProvider).todayPlan(kind);
    });

/// Keeps the native Durood/Istighfar schedule in step with the settings
/// (also after a sync from another device), the dhikr items, the language
/// and app resume
/// (the prayer engine config may have changed with the location).
final dhikrIntervalNativeSyncProvider = Provider<void>((ref) {
  final service = ref.watch(dhikrIntervalServiceProvider);
  var pushing = false;
  var again = false;

  Future<void> push() async {
    if (pushing) {
      again = true;
      return;
    }
    pushing = true;
    try {
      do {
        again = false;
        // A missing setting reads as the defaults (both on, every 30 min),
        // so a new install or an upgrade arms them without writing anything.
        await service.pushToNative();
      } while (again);
    } catch (error) {
      debugPrint('Dhikr interval startup sync failed: $error');
    } finally {
      pushing = false;
    }
  }

  final subscriptions = [
    for (final kind in DhikrIntervalKind.values)
      service.watch(kind).listen((_) => unawaited(push())),
    // "Recited" must point at an item that exists on this phone.
    service
        .watchTrackerItemsSignature()
        .skip(1)
        .listen((_) => unawaited(push())),
  ];
  ref.listen(localeControllerProvider, (previous, next) {
    if (previous != next) unawaited(push());
  });
  // Arm right away, also if the watched streams have not emitted yet.
  unawaited(push());
  final observer = _ResumeObserver(() => unawaited(push()));
  WidgetsBinding.instance.addObserver(observer);
  // iOS: a "Recited" tap on a notification while the app is open.
  void onIosTap() => unawaited(push());
  dhikrIosPendingChanges.addListener(onIosTap);
  ref.onDispose(() {
    dhikrIosPendingChanges.removeListener(onIosTap);
    for (final subscription in subscriptions) {
      subscription.cancel();
    }
    WidgetsBinding.instance.removeObserver(observer);
  });
});

class _ResumeObserver with WidgetsBindingObserver {
  _ResumeObserver(this._onResumed);

  final VoidCallback _onResumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onResumed();
  }
}
