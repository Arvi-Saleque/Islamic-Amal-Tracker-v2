import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/generated/app_localizations.dart';
import '../core/localization/locale_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../features/prayer/data/prayer_notification_scheduler.dart';
import '../features/stats/data/stats_repository_provider.dart';
import 'app_router.dart';

class AmalTrackerApp extends ConsumerWidget {
  const AmalTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final selectedTheme = ref.watch(themeControllerProvider);
    final selectedLocale = ref.watch(localeControllerProvider);

    // Trigger rolling-window prayer notification scheduling on app start.
    // Uses watch so it re-runs if prayer settings change during the session.
    ref.watch(prayerWindowScheduleProvider);
    ref.watch(statsSnapshotBackfillProvider);

    return MaterialApp.router(
      title: 'Amal Tracker',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: AppTheme.fromPreset(selectedTheme),
      locale: selectedLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );
  }
}
