import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/onboarding/presentation/splash_auth_screen.dart';

class _FakeUnauthenticatedAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthUnauthenticated();
}

Widget _buildTestApp({required Locale locale}) {
  final router = GoRouter(
    initialLocation: '/splash_auth',
    routes: [
      GoRoute(
        path: '/splash_auth',
        builder: (context, state) => const SplashAuthScreen(),
      ),
      GoRoute(
        path: '/auth/signup',
        builder: (context, state) =>
            const Scaffold(body: Text('signup_screen')),
      ),
      GoRoute(
        path: '/auth/signin',
        builder: (context, state) =>
            const Scaffold(body: Text('signin_screen')),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) =>
            const Scaffold(body: Text('onboarding_screen')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      authNotifierProvider.overrideWith(_FakeUnauthenticatedAuthNotifier.new),
    ],
    child: MaterialApp.router(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      routerConfig: router,
    ),
  );
}

void main() {
  group('E1 Enforcement: SplashAuthScreen Localization', () {
    testWidgets('renders all strings in English when locale is en', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp(locale: const Locale('en')));
      await tester.pumpAndSettle();

      expect(find.text('Islamic Amal Tracker'), findsOneWidget);
      expect(find.text('Elevate your daily worship'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Already have an account?'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Continue in offline mode'), findsOneWidget);
      expect(find.text('Start Offline'), findsOneWidget);
    });

    testWidgets('renders all strings in Bengali when locale is bn', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp(locale: const Locale('bn')));
      await tester.pumpAndSettle();

      expect(find.text('ইসলামিক আমল ট্র্যাকার'), findsOneWidget);
      expect(find.text('আপনার দৈনন্দিন ইবাদতকে সমৃদ্ধ করুন'), findsOneWidget);
      expect(find.text('অ্যাকাউন্ট তৈরি করুন'), findsOneWidget);
      expect(find.text('ইতিমধ্যে অ্যাকাউন্ট আছে?'), findsOneWidget);
      expect(find.text('সাইন ইন'), findsOneWidget);
      expect(find.text('অফলাইন মোডে চালিয়ে যান'), findsOneWidget);
      expect(find.text('অফলাইনে শুরু করুন'), findsOneWidget);
    });

    testWidgets('decorative icon is excluded from semantics', (tester) async {
      await tester.pumpWidget(_buildTestApp(locale: const Locale('en')));
      await tester.pumpAndSettle();

      final iconFinder = find.byIcon(Icons.mosque_rounded);
      expect(iconFinder, findsOneWidget);

      final excludeSemanticsFinder = find.ancestor(
        of: iconFinder,
        matching: find.byType(ExcludeSemantics),
      );
      expect(excludeSemanticsFinder, findsOneWidget);
    });

    testWidgets('buttons are interactive and navigate correctly', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp(locale: const Locale('en')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('signin_screen'), findsOneWidget);
    });
  });
}
