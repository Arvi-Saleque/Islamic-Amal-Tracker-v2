import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart';
import 'package:islamic_amal_tracker_v2/src/app/app_router.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/application/leaderboard_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/more_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_dashboard_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_date_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/today_dashboard_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/quick_actions/app_shortcuts.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/quick_actions/dhikr_reminder_home_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/section_page.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/providers/partner_sharing_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/routine_times_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/providers/routine_progress_provider.dart';

class _SignedIn extends AuthNotifier {
  @override
  AuthState build() => const AuthAuthenticated(
    AuthUser(id: 'user-1', email: 'user@example.com', displayName: 'Salek'),
  );
}

class _NoFriends extends PartnerSharingController {
  @override
  PartnerSharingState build() => const PartnerSharingState();

  @override
  Future<void> loadStatus() async {}
}

void main() {
  group('Home quick action layout', () {
    test('nothing stored = the 8 default circles', () {
      final layout = HomeQuickLayout.fromJson(null);
      expect(layout.visible, homeShortcutDefaults);
      expect(layout.hidden, {AppShortcut.reading, AppShortcut.friends});
    });

    test('order and hidden survive a round trip', () {
      final layout = HomeQuickLayout(
        order: [
          AppShortcut.stats,
          ...homeShortcutChoices.where((s) => s != AppShortcut.stats),
        ],
        hidden: {AppShortcut.kaza},
      );
      final back = HomeQuickLayout.fromJson(layout.toJson());
      expect(back.order, layout.order);
      expect(back.hidden, {AppShortcut.kaza});
      expect(back.visible.first, AppShortcut.stats);
      expect(back.visible, isNot(contains(AppShortcut.kaza)));
    });

    test('unknown names are dropped, unnamed choices come last, hidden', () {
      final back = HomeQuickLayout.fromJson(
        '{"order":["jamaat","nope","dua"],"hidden":[]}',
      );
      expect(back.order.take(2), [AppShortcut.jamaat, AppShortcut.dua]);
      expect(back.order.toSet(), homeShortcutChoices.toSet());
      expect(back.visible, [AppShortcut.jamaat, AppShortcut.dua]);
    });

    test('a broken value falls back to the defaults', () {
      expect(HomeQuickLayout.fromJson('{').visible, homeShortcutDefaults);
    });
  });

  test('More is the last section and has its own path', () {
    expect(AppSection.values.last, AppSection.more);
    expect(AppRoute.values.last.section, AppSection.more);
    expect(AppRoute.more.path, '/more');
    // Branch index = enum index.
    for (final route in AppRoute.values) {
      expect(route.index, route.section.index);
    }
  });

  testWidgets('More page: profile, progress, two groups, rows and the guide', (
    tester,
  ) async {
    // Tall enough that the whole page is built at once.
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final today = DateTime(2026, 12, 15);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(_SignedIn.new),
          leaderboardEnabledProvider.overrideWithValue(true),
          leaderboardGenderProvider.overrideWithValue(null),
          partnerSharingControllerProvider.overrideWith(_NoFriends.new),
          todayDateProvider.overrideWithValue(today),
          todayReflectionLogsProvider.overrideWith(
            (ref) => Stream.value(const []),
          ),
          routineProgressProvider.overrideWithValue(const AsyncValue.loading()),
          routineDayViewProvider.overrideWith(
            (ref, day) => Completer<Never>().future,
          ),
          activeRemindersCountProvider.overrideWithValue(3),
          homeDailyProgressProvider.overrideWith(
            (ref, day) => const AsyncValue.data(0.5),
          ),
          dhikrReminderTodayProvider.overrideWithValue((
            count: 22,
            target: 176,
            on: true,
          )),
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          themeAnimationDuration: Duration.zero,
          home: const MoreScreen(),
        ),
      ),
    );
    await tester.pump();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text('Salek'), findsOneWidget);
    expect(find.text(bn.moreGroupWorship), findsOneWidget);
    expect(find.text(bn.moreGroupDay), findsOneWidget);
    expect(find.text(bn.moreGroupProgress), findsNothing);
    expect(find.text(bn.moreProgressTitle), findsOneWidget);
    expect(find.text(bn.moreTodayAmal), findsOneWidget);
    expect(find.text('৫০%'), findsOneWidget);
    // "My progress" holds only the member's own figures; the leaderboard is
    // a row of its own (the owner, 2026-12-20).
    expect(find.byKey(const ValueKey('more-stats-pill')), findsOneWidget);
    expect(find.text(bn.moreStatsPillBody), findsOneWidget);
    expect(find.byKey(const ValueKey('more-leaderboard-row')), findsOneWidget);
    expect(find.text(bn.leaderboardGenderButton), findsOneWidget);
    expect(find.text(bn.quickReadingLabel), findsOneWidget);
    expect(find.text(bn.quickFocusLabel), findsOneWidget);
    expect(find.text(bn.dhikrCardTitle), findsOneWidget);
    expect(find.text('২২/১৭৬'), findsOneWidget);
    expect(find.text(bn.partnerTrustedCircleTitle), findsOneWidget);
    expect(find.byTooltip(bn.settings), findsOneWidget);
    expect(find.text(bn.settingsHowToUseTitle), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Drift closes its streams on a zero timer once the tree is gone.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
