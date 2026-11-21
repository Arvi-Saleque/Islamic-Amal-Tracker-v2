import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:home_widget/home_widget.dart';

import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/logout_privacy_guard.dart';

import '../core/feature_flags.dart';
import '../core/localization/generated/app_localizations.dart';
import '../core/localization/locale_controller.dart';
import '../core/theme/app_text_scaler.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_theme_tokens.dart';
import '../core/theme/theme_controller.dart';
import '../features/onboarding/data/onboarding_repository.dart';
import '../features/settings/data/text_reading_settings_repository.dart';
import '../features/partner_sharing/application/partner_stats_snapshot_sync_service.dart';
import '../features/reminders/application/strong_alarm_readiness_controller.dart';
import '../features/reminders/presentation/alarm_ring_screen.dart';
import '../features/reminders/presentation/providers/dhikr_interval_providers.dart';
import '../features/reminders/presentation/providers/reminders_providers.dart';
import '../features/prayer/data/prayer_missed_days_backfill.dart';
import '../features/tracker/presentation/dhikr/providers/dhikr_per_time_startup.dart';
import '../features/prayer/data/prayer_time_cache.dart';
import '../features/stats/data/stats_repository_provider.dart';
import '../features/widgets/services/home_widget_update_service.dart';
import '../features/tracker/presentation/dhikr/providers/pending_dhikr_input_provider.dart';
import 'app_router.dart';
import '../features/routine_times/presentation/routine_nudge_sync.dart';
import '../features/goals/presentation/weekly_review_sync.dart';
import '../features/mentor/presentation/mentor_providers.dart';
import '../features/mentor/presentation/mentor_unlock.dart';
import '../features/strict/presentation/daily_limits_providers.dart';
import '../features/strict/presentation/focus_lock_providers.dart';
import '../features/strict/presentation/salah_lock_providers.dart';
import '../features/strict/presentation/sleep_lock_providers.dart';
import 'meta_app_events_startup.dart';

class AmalTrackerApp extends ConsumerStatefulWidget {
  const AmalTrackerApp({super.key});

  @override
  ConsumerState<AmalTrackerApp> createState() => _AmalTrackerAppState();
}

class _AmalTrackerAppState extends ConsumerState<AmalTrackerApp>
    with WidgetsBindingObserver {
  StreamSubscription<Uri?>? _widgetClickSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_syncHomeWidget);
    _checkInitialWidgetLaunch();

    _widgetClickSubscription = HomeWidget.widgetClicked.listen(
      _handleWidgetClick,
    );
  }

  Future<void> _checkInitialWidgetLaunch() async {
    try {
      final uri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      _handleWidgetClick(uri);
    } catch (_) {
      // Ignore
    }
  }

  void _navigateToRoute(String targetRoute) async {
    final onboardingState = ref.read(onboardingCompletedProvider);
    final replayActive = ref.read(onboardingReplayActiveProvider);
    if (onboardingState.hasValue) {
      if (onboardingState.value == true && !replayActive && mounted) {
        ref
            .read(
              appRouterProvider(
                const AppRouterParams(
                  onboardingCompleted: true,
                  replayActive: false,
                ),
              ),
            )
            .go(targetRoute);
      }
    } else {
      try {
        final completed = await ref.read(onboardingCompletedProvider.future);
        if (completed && !ref.read(onboardingReplayActiveProvider) && mounted) {
          // Wait for MaterialApp.router to fully mount
          Future.delayed(const Duration(milliseconds: 250), () {
            if (mounted && !ref.read(onboardingReplayActiveProvider)) {
              ref
                  .read(
                    appRouterProvider(
                      const AppRouterParams(
                        onboardingCompleted: true,
                        replayActive: false,
                      ),
                    ),
                  )
                  .go(targetRoute);
            }
          });
        }
      } catch (_) {
        // Ignore
      }
    }
  }

  void _handleWidgetClick(Uri? uri) async {
    if (uri == null) return;

    String? targetRoute;

    final uriStr = uri.toString().toLowerCase();
    final host = uri.host.toLowerCase();
    final path = uri.path.toLowerCase();

    if (host == 'routines') {
      targetRoute = '/routines';
    } else if (host == 'dhikir' ||
        host == 'dhikr' ||
        uriStr.contains('dhikir') ||
        uriStr.contains('dhikr')) {
      targetRoute = '/dhikr';
      if (path == '/input') {
        final id = uri.queryParameters['id'];
        if (id != null) {
          ref.read(pendingDhikrInputProvider.notifier).set(id);
        }
      }
    } else if (host == 'prayer' || uriStr.contains('prayer')) {
      targetRoute = '/prayer';
    } else if (host == 'amal' || uriStr.contains('amal')) {
      targetRoute = '/amal';
    }

    if (targetRoute != null) {
      _navigateToRoute(targetRoute);
    }
  }

  @override
  void dispose() {
    _widgetClickSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncHomeWidget());
      unawaited(_syncPartnerStatsSnapshots());
    }
  }

  Future<void> _syncHomeWidget() {
    if (ref.read(logoutPrivacyGuardProvider).asData?.value != false) {
      return Future<void>.value();
    }
    return ref.read(homeWidgetUpdateServiceProvider).syncAndRefresh();
  }

  Future<void> _syncPartnerStatsSnapshots() async {
    if (ref.read(logoutPrivacyGuardProvider).asData?.value != false) return;
    try {
      await ref
          .read(partnerStatsSnapshotSyncServiceProvider)
          .publishRecentSnapshots();
    } catch (_) {
      // Friend sharing must never block app resume.
    }
  }

  @override
  Widget build(BuildContext context) {
    final privacyGuard = ref.watch(logoutPrivacyGuardProvider);
    if (privacyGuard.asData?.value != false) {
      return MaterialApp(
        title: 'Amal Tracker',
        home: Scaffold(
          body: Center(
            child: privacyGuard.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Could not check sign-out safety.'),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(logoutPrivacyGuardProvider),
                        child: const Text('Retry'),
                      ),
                    ],
                  )
                : privacyGuard.asData?.value == true
                ? const _PendingSignOutRecovery()
                : const CircularProgressIndicator(),
          ),
        ),
      );
    }
    final selectedTheme = ref.watch(themeControllerProvider);
    final selectedLocale = ref.watch(localeControllerProvider);
    // The app's own text size (Settings → লেখা ও পড়া), on top of the phone's.
    final textFactor = ref.watch(appTextSettingsProvider).value?.factor ?? 1;
    final onboardingCompleted = ref.watch(onboardingCompletedProvider);
    final onboardingReplayActive = ref.watch(onboardingReplayActiveProvider);

    // Run reminder verification, channel migration, and rolling-window prayer
    // scheduling globally without waiting for the Reminders screen to open.
    ref.watch(reminderStartupProvider);
    ref.watch(prayerReminderWindowAutoRefreshProvider);
    ref.watch(legacyPrayerTimeCacheCleanupProvider);
    ref.watch(prayerMissedDaysBackfillProvider);
    // Dhikr in routine times count per time ("প্রতিবার", 2026-11-20).
    ref.watch(dhikrPerTimeStartupProvider);
    ref.watch(localeReminderRescheduleProvider);
    ref.watch(strongAlarmReadinessProvider);
    ref.watch(statsSnapshotBackfillProvider);
    ref.watch(partnerStatsSnapshotSyncBindingsProvider);
    ref.watch(homeWidgetRefreshBindingsProvider);
    ref.watch(exactAlarmGrantRescheduleProvider);
    ref.watch(deviceTimeZoneRescheduleProvider);
    // Meta install-ad measurement (Android; nothing personal is sent).
    ref.watch(metaAppEventsStartupProvider);
    // Default reminders must not create tracker data before onboarding ends.
    if (onboardingCompleted.asData?.value == true) {
      ref.watch(dhikrIntervalNativeSyncProvider);
      // Automatic routine reminders (off until the user turns them on).
      ref.watch(routineNudgeSyncProvider);
      // Weekly review notification (on by default, only for goal users).
      ref.watch(weeklyReviewSyncProvider);
      // Salah lock plan for the phone (off until the user turns it on).
      ref.watch(salahLockSyncProvider);
      // Focus lock plan (off until the user turns it on).
      ref.watch(focusLockSyncProvider);
      // Sleep lock plan (off until the user turns it on).
      ref.watch(sleepLockSyncProvider);
      // Daily limits (off until the user turns them on).
      ref.watch(dailyLimitSyncProvider);
      // Mentor (held back, see FeatureFlags.mentor): summary upload and
      // the student's mentors' code seeds for hard mode.
      if (FeatureFlags.mentor) {
        ref.watch(mentorSnapshotSyncProvider);
        ref.watch(mentorSeedSyncProvider);
      }
    }

    return onboardingCompleted.when(
      data: (completed) {
        final router = ref.watch(
          appRouterProvider(
            AppRouterParams(
              onboardingCompleted: completed,
              replayActive: onboardingReplayActive,
            ),
          ),
        );
        final theme = AppTheme.fromPreset(selectedTheme);

        return MaterialApp.router(
          title: 'Amal Tracker',
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          theme: theme,
          locale: selectedLocale ?? defaultAppLocale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) {
            final tokens = Theme.of(context).extension<AppThemeTokens>()!;
            return withAppTextScale(
              context,
              Stack(
                children: [
                  child ?? const SizedBox.shrink(),
                  ActiveAlarmOverlayWatcher(accentColor: tokens.primaryAccent),
                ],
              ),
              textFactor,
            );
          },
        );
      },
      error: (error, _) => MaterialApp(
        title: 'Amal Tracker',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.fromPreset(selectedTheme),
        locale: selectedLocale ?? defaultAppLocale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: _StartupError(message: error.toString()),
      ),
      loading: () => MaterialApp(
        title: 'Amal Tracker',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.fromPreset(selectedTheme),
        locale: selectedLocale ?? defaultAppLocale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const _StartupLoading(),
      ),
    );
  }
}

class _PendingSignOutRecovery extends ConsumerStatefulWidget {
  const _PendingSignOutRecovery();

  @override
  ConsumerState<_PendingSignOutRecovery> createState() =>
      _PendingSignOutRecoveryState();
}

class _PendingSignOutRecoveryState
    extends ConsumerState<_PendingSignOutRecovery> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _retryCleanup() async {
    setState(() => _busy = true);
    await ref.read(authNotifierProvider.notifier).retryPendingSignOutCleanup();
    if (mounted) {
      setState(() {
        _busy = false;
        if (ref.read(logoutPrivacyGuardProvider).asData?.value == true) {
          _message =
              'Changes still need the previous account. Sign in below to recover them.';
        }
      });
    }
  }

  Future<void> _recover() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) return;
    setState(() => _busy = true);
    final recovered = await ref
        .read(authNotifierProvider.notifier)
        .recoverPendingSignOut(
          email: _email.text.trim(),
          password: _password.text,
        );
    if (mounted) {
      setState(() {
        _busy = false;
        if (!recovered) {
          _message =
              'Sign in with the previous account to recover its changes.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Finishing sign out to protect your data.'),
              TextButton(
                onPressed: _busy ? null : _retryCleanup,
                child: const Text('Retry cleanup'),
              ),
              const SizedBox(height: 16),
              const Text(
                'If your changes have not synced, sign in with the previous account to recover them.',
              ),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              TextField(
                controller: _password,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              if (_message != null) Text(_message!),
              FilledButton(
                onPressed: _busy ? null : _recover,
                child: const Text('Recover previous account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The startup screens are built before the user's theme is always in
/// place (the first frame logged a null tokens extension), so they fall back
/// to the default preset's colors instead of failing.
AppThemeTokens _startupTokens(BuildContext context) =>
    Theme.of(context).extension<AppThemeTokens>() ??
    AppTheme.tokensForPreset(AppThemePreset.iamLight);

class _StartupLoading extends StatelessWidget {
  const _StartupLoading();

  @override
  Widget build(BuildContext context) {
    final tokens = _startupTokens(context);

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
    final tokens = _startupTokens(context);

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
