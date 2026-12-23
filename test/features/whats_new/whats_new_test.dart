import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/src/core/feature_flags.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_preview.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/presentation/amal_challenge_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_date_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/application/leaderboard_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';
import 'package:islamic_amal_tracker_v2/src/features/whats_new/whats_new.dart';
import 'package:islamic_amal_tracker_v2/src/features/whats_new/whats_new_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Guest extends AuthNotifier {
  @override
  AuthState build() => const AuthUnauthenticated();
}

Widget _app({
  required Widget home,
  AppThemePreset preset = AppThemePreset.iamLight,
  PrayerGender? gender,
  DateTime? today,
  String locale = 'bn',
  double textScale = 1,
}) {
  final day = today ?? DateTime(2026, 12, 20);
  return ProviderScope(
    overrides: [
      authNotifierProvider.overrideWith(_Guest.new),
      leaderboardGenderProvider.overrideWithValue(gender),
      leaderboardEnabledProvider.overrideWithValue(true),
      todayDateProvider.overrideWithValue(day),
      challengeTodayProvider.overrideWithValue(day),
    ],
    child: MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(preset),
      themeAnimationDuration: Duration.zero,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );
}

/// A page with a button that opens the popup.
class _Opener extends StatelessWidget {
  const _Opener();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => showWhatsNewDialog(context),
        child: const Text('open'),
      ),
    ),
  );
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WhatsNewGate.reset();
  });

  group('Seen once per release', () {
    test(
      'due on a new phone and after an update, not after it was shown',
      () async {
        expect(await whatsNewDue(), isTrue);
        SharedPreferences.setMockInitialValues({whatsNewSeenKey: '2.3.19'});
        expect(await whatsNewDue(), isTrue);
        await markWhatsNewSeen();
        expect(await whatsNewDue(), isFalse);
      },
    );
  });

  group('Gate', () {
    test('idle waits until every hold is released', () async {
      expect(WhatsNewGate.busy, isFalse);
      await WhatsNewGate.idle();
      WhatsNewGate.hold();
      var done = false;
      final waiting = WhatsNewGate.idle().then((_) => done = true);
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);
      WhatsNewGate.release();
      await waiting;
      expect(done, isTrue);
    });
  });

  group('Next challenge', () {
    test('announced until its first day, then gone', () {
      expect(nextAmalChallengeAnnounced(DateTime(2026, 12, 20)), isTrue);
      expect(nextAmalChallengeAnnounced(DateTime(2026, 12, 24, 23)), isTrue);
      expect(nextAmalChallengeAnnounced(DateTime(2026, 12, 25)), isFalse);
    });

    test('names 15 Rajab and 24 December', () async {
      await initializeDateFormatting('bn');
      await initializeDateFormatting('en');
      expect(
        nextAmalChallengeText(AppLocalizationsBn()),
        'পরের আমল চ্যালেঞ্জ শুরু ১৫ রজব, ২৪ ডিসেম্বর থেকে, ইনশাআল্লাহ।',
      );
      expect(
        nextAmalChallengeText(AppLocalizationsEn()),
        contains('15 Rajab (24 December)'),
      );
    });

    testWidgets('the ended challenge card says when the next one starts', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(home: const Scaffold(body: AmalChallengeCard())),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('challenge-next-start')), findsOne);
      expect(find.textContaining('১৫ রজব'), findsOne);
    });

    testWidgets('after week 1 hides, a card still says it until 24 Dec', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          home: const Scaffold(body: AmalChallengeCard()),
          today: DateTime(2026, 12, 24),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('challenge-next-start')), findsOne);

      await tester.pumpWidget(
        _app(
          home: const Scaffold(body: AmalChallengeCard()),
          today: DateTime(2026, 12, 25),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('challenge-next-start')), findsNothing);
    });
  });

  group('Popup', () {
    testWidgets('leaderboard first, Rijalul Fajr for a brother', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(home: const _Opener(), gender: PrayerGender.male),
      );
      await _open(tester);
      expect(find.byKey(const ValueKey('whats-new-leaderboard')), findsOne);
      expect(find.byKey(const ValueKey('whats-new-rijalul-fajr')), findsOne);
      expect(find.byKey(const ValueKey('whats-new-trusted-circle')), findsOne);
      expect(
        find.byKey(const ValueKey('whats-new-strict-alarm')),
        FeatureFlags.strictAlarm ? findsOne : findsNothing,
      );
      expect(find.textContaining('১৫ রজব'), findsOne);
      expect(await whatsNewDue(), isFalse);

      await tester.tap(find.byKey(const ValueKey('whats-new-done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('whats-new-leaderboard')), findsNothing);
    });

    testWidgets('no Rijalul Fajr for a sister', (tester) async {
      await tester.pumpWidget(
        _app(home: const _Opener(), gender: PrayerGender.female),
      );
      await _open(tester);
      expect(find.byKey(const ValueKey('whats-new-leaderboard')), findsOne);
      expect(
        find.byKey(const ValueKey('whats-new-rijalul-fajr')),
        findsNothing,
      );
    });

    for (final preset in AppThemePreset.values) {
      testWidgets('${preset.name}: fits at 1.3x text, both languages', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for (final locale in ['bn', 'en']) {
          SharedPreferences.setMockInitialValues({});
          await tester.pumpWidget(
            _app(
              home: const _Opener(),
              preset: preset,
              locale: locale,
              textScale: 1.3,
            ),
          );
          await _open(tester);
          expect(tester.takeException(), isNull);
          expect(find.byKey(const ValueKey('whats-new-done')), findsOne);
          await tester.tap(find.byKey(const ValueKey('whats-new-done')));
          await tester.pumpAndSettle();
        }
      });
    }
  });
}
