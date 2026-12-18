import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:islamic_amal_tracker_v2/core/auth/application/password_recovery_tracker.dart';
import 'package:islamic_amal_tracker_v2/core/supabase/supabase_config.dart';

import '../core/analytics/usage_time_provider.dart';
import '../features/auth/presentation/auth_screens.dart';
import '../features/auth/presentation/update_password_screen.dart';
import '../features/home/presentation/app_shell.dart';
import '../features/home/presentation/section_page.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/quran/domain/quran_models.dart';
import '../features/quran/presentation/quran_reader_screen.dart';

const onboardingPath = '/onboarding';

/// Where a password-reset link lands.
const updatePasswordPath = '/auth/update-password';

/// The old first screen (create account / sign in / start offline). A new
/// install now starts with onboarding as a guest; signing in is in Settings
/// (Profile, Cloud sync). The path still exists so old links land somewhere.
const splashAuthPath = '/splash_auth';

class AppRouterParams {
  const AppRouterParams({
    required this.onboardingCompleted,
    required this.replayActive,
  });

  final bool onboardingCompleted;
  final bool replayActive;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppRouterParams &&
          runtimeType == other.runtimeType &&
          onboardingCompleted == other.onboardingCompleted &&
          replayActive == other.replayActive;

  @override
  int get hashCode => onboardingCompleted.hashCode ^ replayActive.hashCode;
}

String appRouterInitialLocation(AppRouterParams params) {
  if (params.replayActive) return onboardingPath;
  if (!params.onboardingCompleted) return onboardingPath;
  return AppRoute.today.path;
}

final appRouterProvider = Provider.autoDispose
    .family<GoRouter, AppRouterParams>((ref, params) {
      final recoveryRequired = PasswordRecoveryTracker.instance.required;
      final router = GoRouter(
        initialLocation: appRouterInitialLocation(params),
        // Re-run the redirect when a reset link arrives or is finished.
        refreshListenable: SupabaseConfig.isValid ? recoveryRequired : null,
        errorBuilder: (context, state) {
          return const _GoRouterErrorFallback();
        },
        redirect: (context, state) {
          final onOnboarding = state.matchedLocation == onboardingPath;
          final onSplash = state.matchedLocation == splashAuthPath;
          final isAuthRoute = state.matchedLocation.startsWith('/auth/');

          // A reset link signs the user in, so nothing but the new-password
          // screen opens until a new password is saved or they sign out.
          if (SupabaseConfig.isValid) {
            final toUpdatePassword = passwordRecoveryRedirect(
              recoveryRequired: recoveryRequired.value,
              location: state.matchedLocation,
              updatePasswordPath: updatePasswordPath,
            );
            if (toUpdatePassword != null) return toUpdatePassword;
          }

          if (params.replayActive) {
            if (!onOnboarding) {
              return onboardingPath;
            }
            return null;
          }

          if (!params.onboardingCompleted && !onOnboarding && !isAuthRoute) {
            return onboardingPath;
          }
          if (params.onboardingCompleted && (onOnboarding || onSplash)) {
            return AppRoute.today.path;
          }
          return null;
        },
        routes: [
          GoRoute(
            path: splashAuthPath,
            redirect: (context, state) => onboardingPath,
          ),
          GoRoute(
            path: onboardingPath,
            builder: (context, state) => const OnboardingScreen(),
          ),
          GoRoute(
            path: '/auth/signin',
            builder: (context, state) => SignInScreen(
              initialEmail: state.extra is String
                  ? state.extra as String
                  : null,
            ),
          ),
          GoRoute(
            path: '/auth/signup',
            builder: (context, state) => SignUpScreen(
              initialEmail: state.extra is String
                  ? state.extra as String
                  : null,
            ),
          ),
          GoRoute(
            path: '/auth/mismatch',
            builder: (context, state) => const AccountMismatchScreen(),
          ),
          GoRoute(
            path: updatePasswordPath,
            builder: (context, state) => const UpdatePasswordScreen(),
          ),
          // My Day merged into Routines (flow step 3b); old links still work.
          GoRoute(
            path: myDayLegacyPath,
            redirect: (context, state) => AppRoute.routines.path,
          ),
          // The Quran reader at an ayah: /quran/2/255 (quranAyahPath).
          GoRoute(
            path: '/quran/:surah/:ayah',
            builder: (context, state) => QuranReaderScreen(
              start: QuranRef(
                int.tryParse(state.pathParameters['surah'] ?? '') ?? 1,
                int.tryParse(state.pathParameters['ayah'] ?? '') ?? 1,
              ),
              highlight: true,
            ),
          ),
          StatefulShellRoute.indexedStack(
            builder: (context, state, navigationShell) {
              return AppShell(navigationShell: navigationShell);
            },
            branches: [
              for (final route in AppRoute.values)
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: route.path,
                      pageBuilder: (context, state) {
                        return NoTransitionPage<void>(
                          child: SectionPage(section: route.section),
                        );
                      },
                    ),
                  ],
                ),
            ],
          ),
        ],
      );

      // Time on each page (usage_time_tracker.dart). Removed before the
      // router is disposed below.
      final usageTime = ref.read(usageTimeTrackerProvider);
      if (usageTime != null) {
        void trackPage() {
          final page = usagePageName(
            router.routerDelegate.currentConfiguration.uri.path,
          );
          if (page != null) usageTime.pageChanged(page);
        }

        router.routerDelegate.addListener(trackPage);
        ref.onDispose(() => router.routerDelegate.removeListener(trackPage));
      }

      if (SupabaseConfig.isValid) {
        final recovery = PasswordRecoveryTracker.instance;
        void openUpdatePassword() {
          if (recovery.take()) router.go(updatePasswordPath);
        }

        recovery.pending.addListener(openUpdatePassword);
        // A reset link can open the app before this router exists.
        if (recovery.pending.value) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => openUpdatePassword(),
          );
        }

        ref.onDispose(() {
          recovery.pending.removeListener(openUpdatePassword);
          router.dispose();
        });
      } else {
        ref.onDispose(() {
          router.dispose();
        });
      }

      return router;
    });

/// The page name a path counts under in the time report: the tab's name
/// ("prayer", "dua", ...), "onboarding", "auth" or "other"; null before the
/// first page.
String? usagePageName(String path) {
  if (path.isEmpty) return null;
  for (final route in AppRoute.values) {
    if (route.path == path) return route.name;
  }
  if (path == onboardingPath) return 'onboarding';
  if (path.startsWith('/auth/')) return 'auth';
  return 'other';
}

/// The old My Day page's path; it now opens Routines.
const myDayLegacyPath = '/my-day';

enum AppRoute {
  today('/', AppSection.today),
  prayer('/prayer', AppSection.prayer),
  amal('/amal', AppSection.amal),
  dhikr('/dhikr', AppSection.dhikr),
  reading('/reading', AppSection.reading),
  dua('/dua', AppSection.dua),
  reflection('/reflection', AppSection.reflection),
  stats('/stats', AppSection.stats),
  friendSharing('/friend-sharing', AppSection.friendSharing),
  settings('/settings', AppSection.settings),
  reminders('/reminders', AppSection.reminders),
  routines('/routines', AppSection.routines),
  more('/more', AppSection.more);

  const AppRoute(this.path, this.section);

  final String path;
  final AppSection section;
}

class _GoRouterErrorFallback extends StatefulWidget {
  const _GoRouterErrorFallback();

  @override
  State<_GoRouterErrorFallback> createState() => _GoRouterErrorFallbackState();
}

class _GoRouterErrorFallbackState extends State<_GoRouterErrorFallback> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.go('/');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
