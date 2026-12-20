import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_tones.dart';
import 'package:islamic_amal_tracker_v2/src/features/focus/domain/focus_timer.dart';
import 'package:islamic_amal_tracker_v2/src/features/focus/presentation/focus_timer_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/application/leaderboard_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/more_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_dashboard_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_date_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/today_dashboard_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/quick_actions/app_shortcuts.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/quick_actions/dhikr_reminder_home_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/widgets/home_quick_actions_row.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/jamaah_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_settings.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/dhikr_interval_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/routine_times_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/providers/routine_progress_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Guest extends AuthNotifier {
  @override
  AuthState build() => const AuthUnauthenticated();
}

class _NoTimer extends FocusTimerController {
  @override
  FocusTimerState? build() => null;
}

final _overrides = [
  authNotifierProvider.overrideWith(_Guest.new),
  leaderboardGenderProvider.overrideWithValue(null),
  todayDateProvider.overrideWithValue(DateTime(2026, 12, 19)),
  todayReflectionLogsProvider.overrideWith((ref) => Stream.value(const [])),
  routineProgressProvider.overrideWithValue(const AsyncValue.loading()),
  routineDayViewProvider.overrideWith((ref, day) => Completer<Never>().future),
  activeRemindersCountProvider.overrideWithValue(8),
  homeDailyProgressProvider.overrideWith(
    (ref, day) => const AsyncValue.data(0.0),
  ),
  dhikrReminderTodayProvider.overrideWithValue((
    count: 0,
    target: 528,
    on: true,
  )),
  dhikrIntervalSettingsProvider.overrideWith(
    (ref, kind) => Stream.value(DhikrIntervalSettings(kind: kind)),
  ),
  dhikrIntervalStatusProvider.overrideWith(
    (ref) async => const DhikrIntervalStatus(),
  ),
  focusTimerProvider.overrideWith(_NoTimer.new),
  focusSecondsByDayProvider.overrideWithValue(const {}),
  jamaahSettingsProvider.overrideWith(
    (ref) => Stream.value(
      const JamaahSettings(
        regularTimes: {},
        overrideDate: null,
        overrideTimes: {},
      ),
    ),
  ),
];

/// The app around [child] with every provider these screens read stubbed.
Widget appFor(AppThemePreset preset, Widget child) => ProviderScope(
  overrides: _overrides,
  child: MaterialApp(
    locale: const Locale('bn'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromPreset(preset),
    themeAnimationDuration: Duration.zero,
    home: child,
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Theme tones', () {
    for (final preset in AppThemePreset.values) {
      test('${preset.name}: every tone colour is one the theme defines', () {
        final tokens = AppTheme.tokensForPreset(preset);
        final scheme = AppTheme.fromPreset(preset).colorScheme;
        for (final group in AppToneGroup.values) {
          final tone = tokens.tones.of(group);
          expect(
            [tokens.primaryAccent, tokens.secondaryAccent],
            contains(tone.solid),
            reason: '${group.name} accent',
          );
          expect(tone.onSolid, scheme.onPrimary, reason: '${group.name} on');
          expect(tone.tint, scheme.primaryContainer, reason: group.name);
          expect(tone.ink, scheme.onPrimaryContainer, reason: group.name);
          expect(tone.border, tokens.borderColor, reason: group.name);
        }
      });
    }

    test('tones come from the theme: same theme, same tones', () {
      final a = AppTheme.tokensForPreset(AppThemePreset.iamLight).tones;
      final b = AppTheme.tokensForPreset(AppThemePreset.iamLight).tones;
      expect(a.worship.solid, b.worship.solid);
      final aqua = AppTheme.tokensForPreset(AppThemePreset.mosqueAqua).tones;
      expect(aqua.worship.solid, isNot(a.worship.solid));
    });

    test('every quick action has a tone group', () {
      for (final s in AppShortcut.values) {
        expect(AppToneGroup.values, contains(s.toneGroup));
      }
    });
  });

  for (final preset in AppThemePreset.values) {
    testWidgets('${preset.name}: More page lays out without overflow', (
      tester,
    ) async {
      // Tall enough that the whole page is built at once.
      tester.view.physicalSize = const Size(1170, 6000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(appFor(preset, const MoreScreen()));
      await tester.pump();
      final bn = await AppLocalizations.delegate.load(const Locale('bn'));
      expect(find.text(bn.moreGroupWorship), findsOneWidget);
      expect(find.text(bn.moreGroupCount(3)), findsWidgets);
      expect(find.text(bn.settingsHowToUseTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('${preset.name}: Home quick actions lay out without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        appFor(
          preset,
          const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: HomeQuickActionsRow(),
            ),
          ),
        ),
      );
      await tester.pump();
      final bn = await AppLocalizations.delegate.load(const Locale('bn'));
      expect(find.text(bn.dhikrCardTitle), findsOneWidget);
      expect(find.text(bn.quickStatusOn(8)), findsOneWidget);
      expect(find.text(bn.quickFocusLabel), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('large text still lays out (More page, 1.3x)', (tester) async {
    tester.view.physicalSize = const Size(1080, 7000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: appFor(AppThemePreset.iamLight, const MoreScreen()),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
