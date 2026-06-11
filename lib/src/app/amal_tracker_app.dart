import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/generated/app_localizations.dart';
import '../core/localization/locale_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_theme_tokens.dart';
import '../core/theme/theme_controller.dart';
import '../features/onboarding/data/onboarding_repository.dart';
import '../features/reminders/application/strong_alarm_readiness_controller.dart';
import '../features/reminders/presentation/alarm_ring_screen.dart';
import '../features/reminders/presentation/providers/reminders_providers.dart';
import '../features/stats/data/stats_repository_provider.dart';
import '../features/widgets/services/home_widget_update_service.dart';
import 'app_router.dart';



class AmalTrackerApp extends ConsumerStatefulWidget {
  const AmalTrackerApp({super.key});

  @override
  ConsumerState<AmalTrackerApp> createState() => _AmalTrackerAppState();
}

class _AmalTrackerAppState extends ConsumerState<AmalTrackerApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_syncHomeWidget);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncHomeWidget());
    }
  }

  Future<void> _syncHomeWidget() {
    return ref.read(homeWidgetUpdateServiceProvider).syncAndRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final selectedTheme = ref.watch(themeControllerProvider);
    final selectedLocale = ref.watch(localeControllerProvider);
    final onboardingCompleted = ref.watch(onboardingCompletedProvider);

    // Run reminder verification, channel migration, and rolling-window prayer
    // scheduling globally without waiting for the Reminders screen to open.
    ref.watch(reminderStartupProvider);
    ref.watch(localeReminderRescheduleProvider);
    ref.watch(strongAlarmReadinessProvider);
    ref.watch(statsSnapshotBackfillProvider);
    ref.watch(homeWidgetRefreshBindingsProvider);

    return onboardingCompleted.when(
      data: (completed) {
        final router = ref.watch(appRouterProvider(completed));
        final theme = AppTheme.fromPreset(selectedTheme);

        return MaterialApp.router(
          title: 'Amal Tracker',
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          theme: theme,
          locale: selectedLocale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) {
            final tokens = Theme.of(context).extension<AppThemeTokens>()!;
            return Stack(
              children: [
                child ?? const SizedBox.shrink(),
                ActiveAlarmOverlayWatcher(accentColor: tokens.primaryAccent),
              ],
            );
          },
        );
      },
      error: (error, _) => MaterialApp(
        title: 'Amal Tracker',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.fromPreset(selectedTheme),
        locale: selectedLocale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: _StartupError(message: error.toString()),
      ),
      loading: () => MaterialApp(
        title: 'Amal Tracker',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.fromPreset(selectedTheme),
        locale: selectedLocale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const _StartupLoading(),
      ),
    );
  }
}

class _StartupLoading extends StatelessWidget {
  const _StartupLoading();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: Center(
        child: CircularProgressIndicator(color: tokens.primaryAccent),
      ),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(tokens.pagePadding),
          child: Center(
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}
