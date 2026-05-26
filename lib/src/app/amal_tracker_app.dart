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
import 'app_router.dart';

class AmalTrackerApp extends ConsumerWidget {
  const AmalTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTheme = ref.watch(themeControllerProvider);
    final selectedLocale = ref.watch(localeControllerProvider);
    final onboardingCompleted = ref.watch(onboardingCompletedProvider);

    // Trigger rolling-window prayer notification scheduling and core reminders verification on app start.
    ref.watch(reminderStartupProvider);
    ref.watch(localeReminderRescheduleProvider);
    ref.watch(strongAlarmReadinessProvider);
    ref.watch(statsSnapshotBackfillProvider);

    return onboardingCompleted.when(
      data: (completed) {
        final router = ref.watch(appRouterProvider(completed));

        return MaterialApp.router(
          title: 'Amal Tracker',
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          theme: AppTheme.fromPreset(selectedTheme),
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
