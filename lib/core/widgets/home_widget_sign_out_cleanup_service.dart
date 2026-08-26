import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import 'home_widget_data_contract.dart';

abstract interface class HomeWidgetSignOutCleanup {
  Future<void> clear();
}

final homeWidgetSignOutCleanupProvider = Provider<HomeWidgetSignOutCleanup>(
  (ref) => const PlatformHomeWidgetSignOutCleanup(),
);

class PlatformHomeWidgetSignOutCleanup implements HomeWidgetSignOutCleanup {
  const PlatformHomeWidgetSignOutCleanup();

  static const _channel = MethodChannel('iam/prayer_widget');
  static const dataKeys = HomeWidgetDataContract.privateDataKeys;

  @override
  Future<void> clear() async {
    if (!Platform.isAndroid) return;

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
