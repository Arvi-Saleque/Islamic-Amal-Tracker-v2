import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:home_widget/home_widget.dart';

import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/google_auth_config.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/logout_privacy_guard.dart';

import '../core/feature_flags.dart';
import '../core/platform/app_platform.dart';
import '../core/localization/generated/app_localizations.dart';
import '../core/localization/locale_controller.dart';
import '../core/theme/app_text_scaler.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_theme_tokens.dart';
import '../core/theme/theme_controller.dart';
import '../shared/widgets/premium_widgets.dart';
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
import '../features/prayer/presentation/providers/pending_location_setup_provider.dart';
import '../features/demo/demo_recording_seed.dart';
import '../features/auth/presentation/widgets/google_sign_in_button.dart';
import '../features/challenge/data/challenge_server.dart';
import 'app_router.dart';
import '../features/routine_times/presentation/routine_nudge_sync.dart';
import '../features/routine_times/presentation/routine_sticky_sync.dart';
import '../features/routine_times/presentation/routine_support_panel.dart';
import '../features/goals/presentation/weekly_review_sync.dart';
import '../features/mentor/presentation/mentor_providers.dart';
import '../features/mentor/presentation/mentor_unlock.dart';
import '../features/content_filter/presentation/content_filter_providers.dart';
import '../features/strict/presentation/daily_limits_providers.dart';
import '../features/strict/presentation/focus_lock_providers.dart';
import '../features/strict/presentation/salah_lock_providers.dart';
import '../features/strict/presentation/sleep_lock_providers.dart';
import 'meta_app_events_startup.dart';
import 'usage_report_startup.dart';
import 'web_phone_frame.dart';
import '../core/analytics/usage_time_provider.dart';

class AmalTrackerApp extends ConsumerStatefulWidget {
  const AmalTrackerApp({super.key});

  @override
  ConsumerState<AmalTrackerApp> createState() => _AmalTrackerAppState();
}

class _AmalTrackerAppState extends ConsumerState<AmalTrackerApp>
    with WidgetsBindingObserver {
  StreamSubscription<Uri?>? _widgetClickSubscription;

  /// How far the start-up work has got (2026-12-04, Play vitals: slow starts
  /// and "Input dispatching timed out" ANRs on 3-4 GB phones). Everything
  /// used to start while the first screen was drawn, on the same thread.
  /// 0: only what the first screen needs; 1: time-critical background work
  /// ([_stageOneDelay] after the first app frame); 2: the rest.
  int _startupStage = 0;
  bool _startupStagesScheduled = false;
  final List<Timer> _startupTimers = [];
  static const _stageOneDelay = Duration(milliseconds: 1500);
  static const _stageTwoDelay = Duration(seconds: 6);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Time in the app (usage_time_tracker.dart).
    ref.read(usageTimeTrackerProvider)?.start();
    // Home screen widgets exist only on the phone.
    if (!isWebApp) {
      _checkInitialWidgetLaunch();
      _widgetClickSubscription = HomeWidget.widgetClicked.listen(
        _handleWidgetClick,
      );
    }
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
      // "Re-plan" on the missed routine notification.
      if (path == '/replan') {
        ref.read(pendingRoutineReplanProvider.notifier).set(true);
      }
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
      // "Set location" on a widget: the prayer page's location card opens
      // the setup (the page drops the request when a location exists).
      if (path == '/location') {
        ref.read(pendingLocationSetupProvider.notifier).set(true);
      }
    } else if (host == 'amal' || uriStr.contains('amal')) {
      targetRoute = '/amal';
    }

    if (targetRoute != null) {
      _navigateToRoute(targetRoute);
    }
  }

  /// Starts the stage timers once, after the first frame of the real app
  /// (not the start-up loading screen).
  void _scheduleStartupStages() {
    if (_startupStagesScheduled) return;
    _startupStagesScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startupTimers
        ..add(
          Timer(_stageOneDelay, () {
            if (!mounted) return;
            setState(() => _startupStage = 1);
            if (!isWebApp) unawaited(_syncHomeWidget());
          }),
        )
        ..add(
          Timer(_stageTwoDelay, () {
            if (mounted) setState(() => _startupStage = 2);
          }),
        );
    });
  }

  @override
  void dispose() {
    for (final timer in _startupTimers) {
      timer.cancel();
    }
    _widgetClickSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final usageTime = ref.read(usageTimeTrackerProvider);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      usageTime?.paused();
    }
    if (state == AppLifecycleState.resumed) {
      usageTime?.resumed();
      if (!isWebApp) unawaited(_syncHomeWidget());
      unawaited(_syncPartnerStatsSnapshots());
      // Days finished while the app stayed open.
      ref.invalidate(usageReportStartupProvider);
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
    final signingOut = ref.watch(signOutInProgressProvider);
    final selectedTheme = ref.watch(themeControllerProvider);
    final selectedLocale = ref.watch(localeControllerProvider);
    // The guard is set during every sign-out; while that sign-out runs the
    // app stays (under _SigningOutOverlay). A guard left set with no
    // sign-out running means one was cut off.
    final guardPending = privacyGuard.asData?.value == true;
    if (privacyGuard.asData?.value != false && !(guardPending && signingOut)) {
      return MaterialApp(
        title: 'Amal Tracker',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.fromPreset(selectedTheme),
        locale: selectedLocale ?? defaultAppLocale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: privacyGuard.hasError
            ? Builder(
                builder: (context) {
                  final l10n = AppLocalizations.of(context);
                  return Scaffold(
                    body: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l10n.signOutRecoveryCheckFailed),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(logoutPrivacyGuardProvider),
                            child: Text(l10n.signOutRecoveryCheckAgain),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              )
            : guardPending
            ? const _PendingSignOutRecovery()
            : const _StartupLoading(),
      );
    }
    // The app's own text size (Settings → লেখা ও পড়া), on top of the phone's.
    final textFactor = ref.watch(appTextSettingsProvider).value?.factor ?? 1;
    final onboardingCompleted = ref.watch(onboardingCompletedProvider);
    final onboardingReplayActive = ref.watch(onboardingReplayActiveProvider);

    // Background jobs stop while a sign-out runs (as when the guard screen
    // replaced the app): one writing account data mid-cleanup would stop it.
    // They start in stages after the first app frame (_startupStage), so the
    // first screen is drawn before them on slow phones.
    if (!signingOut && _startupStage >= 1) {
      ref.watch(prayerMissedDaysBackfillProvider);
    }
    // Reminders, alarms, widgets and locks are the phone's: the browser
    // build starts none of them (app_platform.dart, isWebApp).
    if (!signingOut && _startupStage >= 1 && !isWebApp) {
      // Run reminder verification, channel migration, and rolling-window prayer
      // scheduling globally without waiting for the Reminders screen to open.
      ref.watch(reminderStartupProvider);
      ref.watch(prayerReminderWindowAutoRefreshProvider);
      ref.watch(localeReminderRescheduleProvider);
      ref.watch(strongAlarmReadinessProvider);
      ref.watch(homeWidgetRefreshBindingsProvider);
      ref.watch(exactAlarmGrantRescheduleProvider);
      ref.watch(deviceTimeZoneRescheduleProvider);
      // Default reminders must not create tracker data before onboarding ends.
      if (onboardingCompleted.asData?.value == true) {
        ref.watch(dhikrIntervalNativeSyncProvider);
        // Salah lock plan for the phone (off until the user turns it on).
        ref.watch(salahLockSyncProvider);
        // Focus lock plan (off until the user turns it on).
        ref.watch(focusLockSyncProvider);
        // Sleep lock plan (off until the user turns it on).
        ref.watch(sleepLockSyncProvider);
        // Daily limits (off until the user turns them on).
        ref.watch(dailyLimitSyncProvider);
        // Content filter: keeps the phone's VPN/accessibility plan current.
        // Held back from 4112 (FeatureFlags.contentFilter).
        if (FeatureFlags.contentFilter) ref.watch(contentFilterSyncProvider);
        // Notifications that stay while chosen routine times run (off until
        // the user turns one on).
        ref.watch(routineStickySyncProvider);
      }
    }
    if (!signingOut && _startupStage >= 2) {
      ref.watch(legacyPrayerTimeCacheCleanupProvider);
      // Dhikr in routine times count per time ("প্রতিবার", 2026-11-20).
      ref.watch(dhikrPerTimeStartupProvider);
      ref.watch(statsSnapshotBackfillProvider);
      ref.watch(partnerStatsSnapshotSyncBindingsProvider);
      // The screen-recording build (DEMO_DATA) sends neither: its demo
      // history must not reach Meta or the usage dashboard.
      if (!kDemoDataBuild) {
        // Meta install-ad measurement (Android; nothing personal is sent).
        if (!isWebApp) ref.watch(metaAppEventsStartupProvider);
        // Daily usage counts, nothing personal (usage_report.dart).
        ref.watch(usageReportStartupProvider);
      }
      // Amal challenge days to the leaderboard (joined, signed-in users).
      ref.watch(challengeDayReporterProvider);
      if (onboardingCompleted.asData?.value == true) {
        // Screen-recording build only: a month of demo history, once.
        if (kDemoDataBuild) ref.watch(demoRecordingSeedProvider);
        if (!isWebApp) {
          // Automatic routine reminders (off until the user turns them on).
          ref.watch(routineNudgeSyncProvider);
          // Weekly review notification (on by default, only for goal users).
          ref.watch(weeklyReviewSyncProvider);
        }
        // Mentor (held back, see FeatureFlags.mentor): summary upload and
        // the student's mentors' code seeds for hard mode.
        if (FeatureFlags.mentor) {
          ref.watch(mentorSnapshotSyncProvider);
          ref.watch(mentorSeedSyncProvider);
        }
      }
    }

    return onboardingCompleted.when(
      data: (completed) {
        _scheduleStartupStages();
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
            final tokens = _startupTokens(context);
            return WebPhoneFrame(
              child: withAppTextScale(
                context,
                Stack(
                  children: [
                    child ?? const SizedBox.shrink(),
                    if (!isWebApp)
                      ActiveAlarmOverlayWatcher(
                        accentColor: tokens.primaryAccent,
                      ),
                    if (signingOut) const _SigningOutOverlay(),
                  ],
                ),
                textFactor,
              ),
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

/// Shown only when a sign-out was cut off (the app closed in the middle):
/// it must finish before any account screen shows, or the previous
/// account can sign in again to keep changes that had not synced.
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
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    await ref.read(authNotifierProvider.notifier).retryPendingSignOutCleanup();
    if (mounted) {
      setState(() {
        _busy = false;
        if (ref.read(logoutPrivacyGuardProvider).asData?.value == true) {
          _message = l10n.signOutRecoveryStillPending;
        }
      });
    }
  }

  Future<void> _recover() async {
    if (_busy) return;
    if (_email.text.trim().isEmpty || _password.text.isEmpty) return;
    final l10n = AppLocalizations.of(context);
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
        if (!recovered) _message = l10n.signOutRecoveryWrongAccount;
      });
    }
  }

  /// For a previous account that signed in with Google (no password).
  Future<void> _recoverWithGoogle() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final recovered = await ref
        .read(authNotifierProvider.notifier)
        .recoverPendingSignOutWithGoogle();
    if (mounted) {
      setState(() {
        _busy = false;
        // null: Google's picker was closed, nothing to say.
        if (recovered == false) _message = l10n.signOutRecoveryWrongAccount;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = _startupTokens(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(tokens.pagePadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: tokens.primaryAccent.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.lock_clock_rounded,
                        size: 44,
                        color: tokens.primaryAccent,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    l10n.signOutRecoveryTitle,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.signOutRecoveryBody,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_busy)
                    const Center(child: CircularProgressIndicator())
                  else
                    PremiumPillButton(
                      label: l10n.signOutRecoveryRetry,
                      onPressed: _retryCleanup,
                      accentColor: tokens.primaryAccent,
                    ),
                  if (_message != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  PremiumCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.signOutRecoveryRecoverHint,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (GoogleAuthConfig.isConfigured) ...[
                          GoogleSignInButton(
                            onPressed: _busy ? null : _recoverWithGoogle,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const AuthOrDivider(),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        PremiumTextField(
                          controller: _email,
                          labelText: l10n.email,
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: Icons.email_rounded,
                          enabled: !_busy,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        PremiumTextField(
                          controller: _password,
                          labelText: l10n.password,
                          prefixIcon: Icons.lock_rounded,
                          obscureText: true,
                          enabled: !_busy,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextButton(
                          onPressed: _busy ? null : _recover,
                          child: Text(l10n.signOutRecoveryRecoverButton),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Covers the app while a sign-out runs, so screens do not flicker as the
/// account's data is removed.
class _SigningOutOverlay extends StatelessWidget {
  const _SigningOutOverlay();

  @override
  Widget build(BuildContext context) {
    final tokens = _startupTokens(context);
    return Positioned.fill(
      child: ColoredBox(
        color: tokens.pageBackground,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: tokens.primaryAccent),
              const SizedBox(height: AppSpacing.md),
              Text(
                AppLocalizations.of(context).signingOut,
                style: Theme.of(context).textTheme.bodyMedium,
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
