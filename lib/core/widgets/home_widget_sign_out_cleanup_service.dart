import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import 'home_widget_data_contract.dart';
import '../../src/features/widgets/services/home_widget_update_service.dart';

abstract interface class HomeWidgetSignOutCleanup {
  Future<void> pauseAndDrain();
  void resume();
  Future<void> clear();
}

final homeWidgetSignOutCleanupProvider = Provider<HomeWidgetSignOutCleanup>(
  (ref) => PlatformHomeWidgetSignOutCleanup(
    ref.read(homeWidgetUpdateServiceProvider),
  ),
);

class PlatformHomeWidgetSignOutCleanup implements HomeWidgetSignOutCleanup {
  const PlatformHomeWidgetSignOutCleanup(this._updateService);

  final HomeWidgetUpdateService _updateService;

  static const _channel = MethodChannel('iam/prayer_widget');
  static const dataKeys = HomeWidgetDataContract.privateDataKeys;

  @override
  Future<void> pauseAndDrain() => _updateService.pauseForSignOut();

  @override
  void resume() => _updateService.resumeAfterSignOutAttempt();

  @override
  Future<void> clear() async {
    if (kIsWeb || !Platform.isAndroid) return;

    Object? firstError;
    StackTrace? firstStackTrace;

    Future<void> runCleanupStep(Future<void> Function() action) async {
      try {
        await action();
      } catch (error, stackTrace) {
        firstError ??= error;
        firstStackTrace ??= stackTrace;
      }
    }

    for (final key in dataKeys) {
      await runCleanupStep(() async {
        await HomeWidget.saveWidgetData<String?>(key, null);
      });
    }

    await runCleanupStep(() async {
      await _channel.invokeMethod<void>('cancelAllHomeWidgetRefreshes');
    });

    await runCleanupStep(() async {
      await HomeWidget.updateWidget(
        qualifiedAndroidName:
            HomeWidgetDataContract.prayerAndroidWidgetQualifiedName,
      );
    });
    await runCleanupStep(() async {
      await HomeWidget.updateWidget(
        qualifiedAndroidName:
            HomeWidgetDataContract.amalAndroidWidgetQualifiedName,
      );
    });
    await runCleanupStep(() async {
      await HomeWidget.updateWidget(
        qualifiedAndroidName:
            HomeWidgetDataContract.dhikirAndroidWidgetQualifiedName,
      );
    });

    final error = firstError;
    if (error != null) {
      Error.throwWithStackTrace(error, firstStackTrace!);
    }
  }
}
